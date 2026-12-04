import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/api/api_client.dart';
import '../../core/api/connector_service.dart';
import '../../core/api/errors.dart';

/// 连接器管理界面：目录 + 实例列表 + OAuth 授权。
class ConnectorsScreen extends ConsumerStatefulWidget {
  const ConnectorsScreen({super.key});

  @override
  ConsumerState<ConnectorsScreen> createState() => _ConnectorsScreenState();
}

class _ConnectorsScreenState extends ConsumerState<ConnectorsScreen> {
  List<Map<String, dynamic>> _catalog = const [];
  List<ConnectorInstance> _instances = const [];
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
      final svc = ConnectorService(inst);
      final catalog = await svc.catalog();
      final instances = await svc.instances();
      if (mounted) {
        setState(() {
          _catalog = catalog;
          _instances = instances;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _test(ConnectorInstance c) async {
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    try {
      final result = await ConnectorService(inst).testInstance(c.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['ok'] == true
                ? '连接器连接正常'
                : '连接失败: ${result['error'] ?? '未知错误'}'),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _oauth(String kind) async {
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    try {
      await ConnectorService(inst).startOAuth(kind);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('OAuth 已发起，请在浏览器完成授权')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('连接器'),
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
                    if (_instances.isNotEmpty) ...[
                      Text('已连接实例',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      for (final c in _instances)
                        _instanceCard(context, c),
                      const SizedBox(height: 24),
                    ],
                    Text('连接器目录',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (_catalog.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          '暂无可用连接器',
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    for (final c in _catalog) _catalogCard(context, c),
                  ],
                ),
    );
  }

  Widget _instanceCard(BuildContext context, ConnectorInstance c) {
    final scheme = Theme.of(context).colorScheme;
    final icon = _connectorIcon(c.kind, c.name);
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
              color: kAppleGreen.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: kAppleGreen),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.name,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  c.kind,
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => _test(c),
            icon: const Icon(Icons.wifi_tethering, size: 18),
            label: const Text('测试'),
          ),
        ],
      ),
    );
  }

  /// 根据连接器 kind/name 返回对应图标。
  IconData _connectorIcon(String kind, String name) {
    final key = '${kind}_$name'.toLowerCase();
    if (key.contains('notion')) return Icons.article_outlined;
    if (key.contains('figma')) return Icons.design_services_outlined;
    if (key.contains('github') || key.contains('gitlab')) return Icons.code;
    if (key.contains('slack')) return Icons.tag;
    if (key.contains('feishu') || key.contains('lark')) return Icons.flight;
    if (key.contains('dingtalk') || key.contains('ding')) return Icons.bolt;
    if (key.contains('wecom') || key.contains('wechat') || key.contains('weixin')) {
      return Icons.chat;
    }
    if (key.contains('google') || key.contains('gmail')) return Icons.email_outlined;
    if (key.contains('drive') || key.contains('doc')) return Icons.cloud_outlined;
    if (key.contains('calendar')) return Icons.calendar_month;
    if (key.contains('linear') || key.contains('jira')) return Icons.task_alt;
    if (key.contains('database') || key.contains('sql') || key.contains('mongo')) {
      return Icons.storage;
    }
    if (key.contains('mcp')) return Icons.hub_outlined;
    return Icons.add_link;
  }

  Widget _catalogCard(BuildContext context, Map<String, dynamic> c) {
    final scheme = Theme.of(context).colorScheme;
    final name = c['name']?.toString() ?? c['kind']?.toString() ?? '';
    final kind = c['kind']?.toString() ?? '';
    final icon = _connectorIcon(kind, name);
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
            child: Icon(icon, color: kAppleBlue),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                if (kind.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    kind,
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
          FilledButton.tonal(
            onPressed: kind.isNotEmpty ? () => _oauth(kind) : null,
            child: const Text('连接'),
          ),
        ],
      ),
    );
  }
}
