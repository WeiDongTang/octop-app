import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/api/api_client.dart';
import '../../core/api/channel_service.dart';
import '../../core/api/errors.dart';

/// 通道管理界面：IM 通道列表（飞书/钉钉/微信/企微）。
class ChannelsScreen extends ConsumerStatefulWidget {
  const ChannelsScreen({super.key, required this.agentId});

  final String agentId;

  @override
  ConsumerState<ChannelsScreen> createState() => _ChannelsScreenState();
}

class _ChannelsScreenState extends ConsumerState<ChannelsScreen> {
  List<Channel> _channels = const [];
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
      final channels = await ChannelService(inst).list(widget.agentId);
      if (mounted) setState(() => _channels = channels);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _test(Channel c) async {
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    try {
      final result = await ChannelService(inst).test(widget.agentId, c.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['ok'] == true
                ? '通道连接正常'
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

  Future<void> _generateQrcode(String platform) async {
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    try {
      final result = await ChannelService(inst)
          .generateQrcode(widget.agentId, platform);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('二维码已生成: ${result.toString()}')),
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
        title: const Text('通道'),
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
                    if (_channels.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          '暂无通道，点击下方平台生成二维码接入',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    for (final c in _channels) _channelCard(context, c),
                    const SizedBox(height: 24),
                    Text('接入平台',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    _platformButtons(context),
                  ],
                ),
    );
  }

  Widget _channelCard(BuildContext context, Channel c) {
    final scheme = Theme.of(context).colorScheme;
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
            child: const Icon(Icons.forum, color: kAppleBlue),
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

  Widget _platformButtons(BuildContext context) {
    final platforms = [
      ('wecom', '企业微信', Icons.business),
      ('weixin', '微信', Icons.chat),
      ('feishu', '飞书', Icons.flight),
      ('dingtalk', '钉钉', Icons.bolt),
    ];
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final (id, name, icon) in platforms)
          FilledButton.tonalIcon(
            onPressed: () => _generateQrcode(id),
            icon: Icon(icon, size: 18),
            label: Text(name),
          ),
      ],
    );
  }
}
