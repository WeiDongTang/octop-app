import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../app/theme_state.dart';
import '../../core/api/api_client.dart';
import '../../core/store/instance_store.dart';
import 'acp_screen.dart';
import 'admin/admin_screen.dart';
import 'connectors_screen.dart';
import 'models_screen.dart';
import 'voice_screen.dart';

/// 更多界面：系统状态、连接器、模型、语音、用户管理等入口。
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(instanceProvider).current;
    return Scaffold(
      appBar: AppBar(title: const Text('更多')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          // 当前实例信息卡。
          if (current != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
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
                      child: const Icon(Icons.dns, color: kAppleBlue),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            current.name,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${current.normalizedBaseUrl} · ${current.username}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          _group(context, [
            _item(context, Icons.monitor_heart_outlined, '系统状态',
                () => _open(context, const AdminScreen())),
            _item(context, Icons.model_training, '模型', () => _open(context, const ModelsScreen())),
            _item(context, Icons.record_voice_over, '语音', () => _open(context, const VoiceScreen())),
          ]),

          _group(context, [
            _item(context, Icons.cable, '连接器',
                () => _open(context, const ConnectorsScreen())),
            _item(context, Icons.terminal, 'ACP 运行器',
                () => _open(context, const AcpScreen())),
            _item(context, Icons.extension, '插件', () => _snack(context, '插件')),
          ]),

          _group(context, [
            _item(context, Icons.settings, '设置', () => _snack(context, '设置')),
            _item(context, Icons.swap_horiz, '切换实例', () => _snack(context, '切换实例')),
          ]),

          _group(context, [
            ListTile(
              leading: const Icon(Icons.brightness_6, color: kAppleBlue),
              title: const Text('深色模式', style: TextStyle(fontSize: 16)),
              trailing: Switch(
                value: ref.watch(themeProvider).mode == AppThemeMode.dark,
                onChanged: (_) => ref.read(themeProvider.notifier).toggle(),
              ),
            ),
          ]),

          _group(context, [
            ListTile(
              leading: const Icon(Icons.logout, color: kAppleRed),
              title: const Text('退出登录',
                  style: TextStyle(color: kAppleRed, fontSize: 16)),
              onTap: () async => _logout(context, ref),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _group(BuildContext context, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(
                height: 0.5,
                indent: 56,
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
          ],
        ],
      ),
    );
  }

  Widget _item(BuildContext context, IconData icon, String label,
      VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: kAppleBlue),
      title: Text(label, style: const TextStyle(fontSize: 16)),
      trailing: Icon(Icons.chevron_right,
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
      onTap: onTap,
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  void _snack(BuildContext context, String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label 将在后续版本提供')),
    );
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final current = ref.read(instanceProvider).current;
    if (current == null) return;
    await InstanceStore.remove(current.id);
    final all = await InstanceStore.loadAll();
    ref.read(instanceProvider.notifier).setInstances(all);
  }
}
