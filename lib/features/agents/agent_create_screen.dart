import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/agent_service.dart';
import '../../core/api/api_client.dart';
import '../../core/api/errors.dart';

/// 创建专家表单。
/// 字段对齐 Octop `POST /agents`：name、persona_mbti、default_model、
/// system_prompt、description、icon、template_name、config。
class AgentCreateScreen extends ConsumerStatefulWidget {
  const AgentCreateScreen({super.key});

  @override
  ConsumerState<AgentCreateScreen> createState() => _AgentCreateScreenState();
}

class _AgentCreateScreenState extends ConsumerState<AgentCreateScreen> {
  final _nameCtrl = TextEditingController();
  final _mbtiCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _promptCtrl = TextEditingController();

  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mbtiCtrl.dispose();
    _modelCtrl.dispose();
    _descCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写专家名称')),
      );
      return;
    }
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;

    setState(() => _saving = true);
    try {
      final payload = <String, dynamic>{
        'name': name,
        if (_mbtiCtrl.text.trim().isNotEmpty)
          'persona_mbti': _mbtiCtrl.text.trim(),
        if (_modelCtrl.text.trim().isNotEmpty)
          'default_model': _modelCtrl.text.trim(),
        if (_descCtrl.text.trim().isNotEmpty)
          'description': _descCtrl.text.trim(),
        if (_promptCtrl.text.trim().isNotEmpty)
          'system_prompt': _promptCtrl.text.trim(),
      };
      await AgentService(inst).create(payload);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('创建专家')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: '名称 *',
                hintText: '例如：家庭主助手',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _mbtiCtrl,
              decoration: const InputDecoration(
                labelText: 'MBTI 人格',
                hintText: '例如：ENFJ（可选）',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _modelCtrl,
              decoration: const InputDecoration(
                labelText: '默认模型',
                hintText: '例如：gpt-4o（可选，留空用实例默认）',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: '描述',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _promptCtrl,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: '系统提示词',
                hintText: '定义专家的角色与行为（可选）',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('创建'),
            ),
          ],
        ),
      ),
    );
  }
}
