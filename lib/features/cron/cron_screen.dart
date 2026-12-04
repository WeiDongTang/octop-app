import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/agent_service.dart';
import '../../core/api/api_client.dart';
import '../../core/api/cron_service.dart';
import '../../core/api/errors.dart';
import '../../shared/widgets/states.dart';

/// 定时任务界面：选择一个专家，管理其定时任务。
class CronScreen extends ConsumerStatefulWidget {
  const CronScreen({super.key});

  @override
  ConsumerState<CronScreen> createState() => _CronScreenState();
}

class _CronScreenState extends ConsumerState<CronScreen> {
  List<Agent> _agents = const [];
  String? _agentId;
  List<CronJob> _jobs = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAgents();
  }

  Future<void> _loadAgents() async {
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    try {
      final agents = await AgentService(inst).list();
      if (mounted) {
        setState(() => _agents = agents);
        if (agents.isNotEmpty && _agentId == null) {
          _selectAgent(agents.first.id);
        }
      }
    } catch (_) {}
  }

  void _selectAgent(String id) {
    setState(() => _agentId = id);
    _loadJobs(id);
  }

  Future<void> _loadJobs(String agentId) async {
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final jobs = await CronService(inst).list(agentId);
      if (mounted) setState(() => _jobs = jobs);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _runNow(CronJob job) async {
    final inst = ref.read(instanceProvider).current;
    final agentId = _agentId;
    if (inst == null || agentId == null) return;
    try {
      await CronService(inst).runNow(agentId, job.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已触发立即运行')),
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

  Future<void> _toggle(CronJob job) async {
    final inst = ref.read(instanceProvider).current;
    final agentId = _agentId;
    if (inst == null || agentId == null) return;
    try {
      await CronService(inst)
          .update(agentId, job.id, {'enabled': !job.enabled});
      await _loadJobs(agentId);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('定时任务')),
      body: Column(
        children: [
          if (_agents.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: DropdownButtonFormField<String>(
                initialValue: _agentId,
                decoration: const InputDecoration(
                  labelText: '选择专家',
                  border: OutlineInputBorder(),
                ),
                items: _agents
                    .map((a) => DropdownMenuItem(
                          value: a.id,
                          child: Text(a.name),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) _selectAgent(v);
                },
              ),
            ),
          Expanded(
            child: _loading
                ? const LoadingState()
                : _error != null
                    ? ErrorState(message: _error!)
                    : _jobs.isEmpty
                        ? const EmptyState(
                            icon: Icons.schedule,
                            title: '暂无定时任务',
                            subtitle: '定时任务功能让你安排专家按时执行',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _jobs.length,
                            itemBuilder: (context, i) => _CronCard(
                              job: _jobs[i],
                              onToggle: () => _toggle(_jobs[i]),
                              onRunNow: () => _runNow(_jobs[i]),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _CronCard extends StatelessWidget {
  const _CronCard({
    required this.job,
    required this.onToggle,
    required this.onRunNow,
  });

  final CronJob job;
  final VoidCallback onToggle;
  final VoidCallback onRunNow;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    job.name ?? '未命名任务',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Switch(value: job.enabled, onChanged: (_) => onToggle()),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.schedule, size: 16, color: scheme.primary),
                const SizedBox(width: 6),
                Text(job.trigger, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              job.prompt,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRunNow,
                icon: const Icon(Icons.play_circle_outline, size: 18),
                label: const Text('立即运行'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
