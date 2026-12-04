import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor:
              running ? scheme.primaryContainer : scheme.surfaceContainerHighest,
          child: Text(agent.name.isNotEmpty ? agent.name[0] : '?'),
        ),
        title: Row(
          children: [
            Expanded(child: Text(agent.name, overflow: TextOverflow.ellipsis)),
            if (agent.unreadCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: scheme.error,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${agent.unreadCount}',
                  style: const TextStyle(fontSize: 12, color: Colors.white),
                ),
              ),
          ],
        ),
        subtitle: Text(
          agent.description?.isNotEmpty == true
              ? agent.description!
              : (agent.personaMbti != null ? 'MBTI: ${agent.personaMbti}' : ''),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: running ? Colors.green : Colors.grey,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: Icon(running ? Icons.stop_circle : Icons.play_circle),
              onPressed: onToggle,
            ),
          ],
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
