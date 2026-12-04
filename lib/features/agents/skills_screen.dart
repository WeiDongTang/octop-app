import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/errors.dart';
import '../../core/api/skill_service.dart';

/// 技能管理界面：已安装技能列表 + 启用/禁用。
class SkillsScreen extends ConsumerStatefulWidget {
  const SkillsScreen({super.key, required this.agentId});

  final String agentId;

  @override
  ConsumerState<SkillsScreen> createState() => _SkillsScreenState();
}

class _SkillsScreenState extends ConsumerState<SkillsScreen> {
  List<Skill> _skills = const [];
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
      final skills = await SkillService(inst).list(widget.agentId);
      if (mounted) setState(() => _skills = skills);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(Skill skill, bool enabled) async {
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    try {
      await SkillService(inst).setEnabled(widget.agentId, skill.slug, enabled);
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('技能'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _skills.isEmpty
                  ? const Center(child: Text('暂无技能'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _skills.length,
                      itemBuilder: (context, i) => _SkillTile(
                        skill: _skills[i],
                        onToggle: (v) => _toggle(_skills[i], v),
                      ),
                    ),
    );
  }
}

class _SkillTile extends StatelessWidget {
  const _SkillTile({required this.skill, required this.onToggle});

  final Skill skill;
  final void Function(bool) onToggle;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(skill.name ?? skill.slug),
        subtitle: skill.description != null
            ? Text(
                skill.description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: Switch(value: skill.enabled, onChanged: onToggle),
      ),
    );
  }
}
