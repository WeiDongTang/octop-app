import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/api/agent_service.dart';
import '../../core/api/api_client.dart';
import '../../core/api/errors.dart';
import 'channels_screen.dart';
import 'memory_screen.dart';
import 'skills_screen.dart';
import 'workspace_screen.dart';

/// 专家详情页：展示基本信息、运行状态，提供启停/重载/删除操作。
/// 更多管理（技能/记忆/定时/通道）通过 Tab 或入口跳转。
class AgentDetailScreen extends ConsumerStatefulWidget {
  const AgentDetailScreen({super.key, required this.agentId});

  final String agentId;

  @override
  ConsumerState<AgentDetailScreen> createState() => _AgentDetailScreenState();
}

class _AgentDetailScreenState extends ConsumerState<AgentDetailScreen> {
  Agent? _agent;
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
      final agent = await AgentService(inst).get(widget.agentId);
      if (mounted) setState(() => _agent = agent);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _action(Future<void> Function(AgentService) fn) async {
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    try {
      await fn(AgentService(inst));
      await _load();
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
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_agent?.name ?? '专家详情'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _buildBody(context, scheme),
    );
  }

  Widget _buildBody(BuildContext context, ColorScheme scheme) {
    final agent = _agent!;
    final running = agent.isRunning;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 头部
        Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: running
                    ? scheme.primary.withValues(alpha: 0.15)
                    : scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  agent.name.isNotEmpty ? agent.name[0] : '?',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: running ? scheme.primary : scheme.onSurface,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(agent.name, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: running ? kAppleGreen : scheme.outlineVariant,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        running ? '运行中' : '已停止',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // 基本信息
        if (agent.description?.isNotEmpty == true) ...[
          _infoRow(context, '描述', agent.description!),
        ],
        if (agent.personaMbti?.isNotEmpty == true) ...[
          _infoRow(context, 'MBTI 人格', agent.personaMbti!),
        ],
        if (agent.defaultModel?.isNotEmpty == true) ...[
          _infoRow(context, '默认模型', agent.defaultModel!),
        ],
        if (agent.systemPrompt?.isNotEmpty == true) ...[
          _infoRow(context, '系统提示', agent.systemPrompt!, multiLine: true),
        ],
        const SizedBox(height: 24),

        // 操作按钮
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () =>
                    _action((s) => running ? s.stop(agent.id) : s.start(agent.id)),
                icon: Icon(running ? Icons.stop : Icons.play_arrow),
                label: Text(running ? '停止' : '启动'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _action((s) => s.reload(agent.id)),
                icon: const Icon(Icons.restart_alt),
                label: const Text('重载'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _confirmDelete(agent),
          icon: const Icon(Icons.delete_outline),
          label: const Text('删除专家'),
          style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
        ),

        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 8),

        // 管理入口
        _entry(context, Icons.extension, '技能', '管理已安装技能与 Skill Hub',
            () => _open(SkillsScreen(agentId: agent.id))),
        _entry(context, Icons.psychology, '记忆', '查看/编辑 MEMORY.md 与 USER.md',
            () => _open(MemoryScreen(agentId: agent.id))),
        _entry(context, Icons.folder, '工作区文件', '浏览专家工作区文件',
            () => _open(WorkspaceScreen(agentId: agent.id))),
        _entry(context, Icons.forum, '通道', '配置 IM 通道（飞书/钉钉/微信/企微）',
            () => _open(ChannelsScreen(agentId: agent.id))),
      ],
    );
  }

  void _open(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Widget _infoRow(BuildContext context, String label, String value,
      {bool multiLine = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: multiLine ? null : 2,
            overflow: multiLine ? null : TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _entry(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Future<void> _confirmDelete(Agent agent) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除专家'),
        content: Text('确定删除「${agent.name}」吗？此操作不可恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _action((s) => s.delete(agent.id));
      if (mounted) Navigator.pop(context);
    }
  }
}
