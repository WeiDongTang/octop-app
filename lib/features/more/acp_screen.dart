import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/api/acp_service.dart';
import '../../core/api/api_client.dart';
import '../../core/api/errors.dart';

/// ACP（Agent Client Protocol）运行器管理界面。
class AcpScreen extends ConsumerStatefulWidget {
  const AcpScreen({super.key});

  @override
  ConsumerState<AcpScreen> createState() => _AcpScreenState();
}

class _AcpScreenState extends ConsumerState<AcpScreen> {
  Map<String, dynamic>? _data;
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
      final data = await AcpService(inst).list();
      if (mounted) setState(() => _data = data);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final runners = _data?['runners'] ?? _data?['items'] ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: const Text('ACP 运行器'),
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
                    Text('ACP 运行器',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      'ACP（Agent Client Protocol）支持将任务委托给外部编码代理，如 OpenCode、CodeBuddy、Claude Code、Codex。',
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (runners is List && runners.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          '暂无运行器配置',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    if (runners is List)
                      for (final r in runners) _runnerCard(context, r),
                  ],
                ),
    );
  }

  Widget _runnerCard(BuildContext context, dynamic runner) {
    final scheme = Theme.of(context).colorScheme;
    final name = runner is Map
        ? (runner['name']?.toString() ?? runner['command']?.toString() ?? '')
        : runner.toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: kAppleBlue.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.terminal, color: kAppleBlue),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
