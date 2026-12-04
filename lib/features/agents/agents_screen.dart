import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/api/agent_service.dart';
import '../../core/api/api_client.dart';
import '../../core/api/errors.dart';
import 'agent_create_screen.dart';
import 'agent_detail_screen.dart';

/// 专家列表界面。
class AgentsScreen extends ConsumerStatefulWidget {
  const AgentsScreen({super.key});

  @override
  ConsumerState<AgentsScreen> createState() => _AgentsScreenState();
}

class _AgentsScreenState extends ConsumerState<AgentsScreen> {
  List<Agent> _agents = const [];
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
      final agents = await AgentService(inst).list();
      if (mounted) setState(() => _agents = agents);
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
        title: const Text('专家'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorView(message: _error!, onRetry: _load)
              : _agents.isEmpty
                  ? const Center(child: Text('暂无专家'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _agents.length,
                        itemBuilder: (context, i) => _AgentCard(
                          agent: _agents[i],
                          onToggle: () => _toggle(_agents[i]),
                          onTap: () => _openDetail(_agents[i]),
                        ),
                      ),
                    ),
      floatingActionButton: FloatingActionButton(
        onPressed: _create,
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _toggle(Agent a) async {
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    try {
      if (a.isRunning) {
        await AgentService(inst).stop(a.id);
      } else {
        await AgentService(inst).start(a.id);
      }
      await _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  void _create() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AgentCreateScreen()),
    ).then((created) {
      if (created == true) _load();
    });
  }

  void _openDetail(Agent a) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AgentDetailScreen(agentId: a.id)),
    ).then((_) => _load());
  }
}

class _AgentCard extends StatelessWidget {
  const _AgentCard({
    required this.agent,
    required this.onToggle,
    required this.onTap,
  });

  final Agent agent;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final running = agent.isRunning;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // iOS 圆角方形头像。
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: running
                        ? scheme.primary.withValues(alpha: 0.15)
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      agent.name.isNotEmpty ? agent.name[0] : '?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: running ? scheme.primary : scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // 名称与描述。
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              agent.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (agent.unreadCount > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: scheme.error,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${agent.unreadCount}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        agent.description?.isNotEmpty == true
                            ? agent.description!
                            : (agent.personaMbti != null
                                ? 'MBTI: ${agent.personaMbti}'
                                : ''),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // 状态点 + 启停。
                Column(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: running ? kAppleGreen : scheme.outlineVariant,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: onToggle,
                      child: Icon(
                        running
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_fill,
                        size: 28,
                        color: running ? scheme.primary : scheme.outline,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('重试')),
        ],
      ),
    );
  }
}
