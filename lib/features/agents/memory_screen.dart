import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/errors.dart';
import '../../core/api/memory_service.dart';

/// 记忆管理界面：查看/编辑 MEMORY.md 与 USER.md，浏览每日记忆。
class MemoryScreen extends ConsumerStatefulWidget {
  const MemoryScreen({super.key, required this.agentId});

  final String agentId;

  @override
  ConsumerState<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends ConsumerState<MemoryScreen> {
  String? _strong;
  String? _user;
  List<String> _daily = const [];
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
      final svc = MemoryService(inst);
      final strong = await svc.readStrong(widget.agentId);
      final user = await svc.readUser(widget.agentId);
      final daily = await svc.listDaily(widget.agentId);
      if (mounted) {
        setState(() {
          _strong = strong;
          _user = user;
          _daily = daily;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editStrong() async {
    final result = await _editDialog('编辑 MEMORY.md', _strong ?? '');
    if (result == null) return;
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    try {
      await MemoryService(inst).writeStrong(widget.agentId, result);
      if (mounted) {
        setState(() => _strong = result);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('MEMORY.md 已保存')),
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

  Future<void> _editUser() async {
    final result = await _editDialog('编辑 USER.md', _user ?? '');
    if (result == null) return;
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    try {
      await MemoryService(inst).writeUser(widget.agentId, result);
      if (mounted) {
        setState(() => _user = result);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('USER.md 已保存')),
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

  Future<String?> _editDialog(String title, String initial) {
    final ctrl = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          maxLines: 12,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('记忆'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _section(
                      context,
                      'MEMORY.md',
                      '长期项目记忆（用户维护）',
                      _strong ?? '（空）',
                      onEdit: _editStrong,
                    ),
                    const SizedBox(height: 24),
                    _section(
                      context,
                      'USER.md',
                      '关于用户的记录',
                      _user ?? '（空）',
                      onEdit: _editUser,
                    ),
                    const SizedBox(height: 24),
                    Text('每日记忆', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (_daily.isEmpty)
                      const Text('暂无每日记忆')
                    else
                      ..._daily.map((f) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: const Icon(Icons.event_note),
                              title: Text(f),
                            ),
                          )),
                  ],
                ),
    );
  }

  Widget _section(
    BuildContext context,
    String title,
    String subtitle,
    String content, {
    required VoidCallback onEdit,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            IconButton(onPressed: onEdit, icon: const Icon(Icons.edit)),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            content,
            maxLines: 10,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
