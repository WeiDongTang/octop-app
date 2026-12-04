import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/admin_service.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/errors.dart';
import 'users_screen.dart';

/// 系统状态监控面板：概览 + 指标 + 用量。
class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  Map<String, dynamic>? _overview;
  Map<String, dynamic>? _metrics;
  Map<String, dynamic>? _usage;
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
      final svc = AdminService(inst);
      final overview = await svc.overview();
      final metrics = await svc.metrics();
      Map<String, dynamic>? usage;
      try {
        usage = await svc.usageSummary();
      } catch (_) {
        // usage 可能无权限，忽略。
      }
      if (mounted) {
        setState(() {
          _overview = overview;
          _metrics = metrics;
          _usage = usage;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('系统状态'),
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
                    // 概览指标卡。
                    Row(
                      children: [
                        _metricCard(context, '用户',
                            _num(_overview?['user_count'])),
                        const SizedBox(width: 12),
                        _metricCard(context, '专家',
                            _num(_overview?['agent_count'])),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _metricCard(context, '消息总数',
                            _num(_metrics?['messages_total'])),
                        const SizedBox(width: 12),
                        _metricCard(context, '定时运行',
                            _num(_metrics?['cron_runs_total'])),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _metricCard(context, '活跃专家',
                            _num(_metrics?['agent_active'])),
                        const SizedBox(width: 12),
                        _metricCard(context, '流错误',
                            _num(_metrics?['stream_errors_total'])),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // 用量。
                    if (_usage != null) ...[
                      Text('Token 用量',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      _usageCard(context),
                      const SizedBox(height: 16),
                    ],

                    // 用户管理入口。
                    Material(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      child: ListTile(
                        leading: const Icon(Icons.manage_accounts,
                            color: kAppleBlue),
                        title: const Text('用户管理',
                            style: TextStyle(fontSize: 16)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const UsersScreen()),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  String _num(dynamic v) {
    if (v == null) return '—';
    return v.toString();
  }

  Widget _metricCard(BuildContext context, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _usageCard(BuildContext context) {
    final usage = _usage!;
    final keys = usage.keys.take(6).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          for (final k in keys)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(k, style: const TextStyle(fontSize: 14)),
                  Text(
                    usage[k]?.toString() ?? '—',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
