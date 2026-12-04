import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/errors.dart';
import '../../core/api/workspace_service.dart';

/// 工作区文件浏览器：树形浏览专家工作区文件，查看内容。
class WorkspaceScreen extends ConsumerStatefulWidget {
  const WorkspaceScreen({super.key, required this.agentId});

  final String agentId;

  @override
  ConsumerState<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends ConsumerState<WorkspaceScreen> {
  String _path = '.';
  List<WorkspaceEntry> _entries = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries =
          await WorkspaceService(inst).tree(widget.agentId, path: _path);
      if (mounted) setState(() => _entries = entries);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _enter(WorkspaceEntry entry) {
    if (entry.isDir) {
      setState(() => _path = entry.path);
      _load();
    } else {
      _viewFile(entry);
    }
  }

  Future<void> _viewFile(WorkspaceEntry entry) async {
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    try {
      final content =
          await WorkspaceService(inst).readFile(widget.agentId, entry.path);
      if (mounted) {
        await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(entry.name),
            content: SingleChildScrollView(
              child: SelectableText(
                content,
                maxLines: 40,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('关闭'),
              ),
            ],
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  void _goUp() {
    if (_path == '.' || _path.isEmpty) return;
    final parts = _path.split('/')..removeLast();
    setState(() => _path = parts.isEmpty ? '.' : parts.join('/'));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_path),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _path == '.' ? () => Navigator.pop(context) : _goUp,
        ),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _entries.isEmpty
                  ? const Center(child: Text('空目录'))
                  : ListView.builder(
                      itemCount: _entries.length,
                      itemBuilder: (context, i) => ListTile(
                        leading: Icon(
                          _entries[i].isDir
                              ? Icons.folder
                              : Icons.insert_drive_file_outlined,
                        ),
                        title: Text(_entries[i].name),
                        subtitle: _entries[i].size != null
                            ? Text('${_entries[i].size} bytes')
                            : null,
                        onTap: () => _enter(_entries[i]),
                      ),
                    ),
    );
  }
}
