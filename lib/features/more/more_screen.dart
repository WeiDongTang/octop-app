import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/store/instance_store.dart';

/// 更多界面：系统状态、设置、实例切换、退出登录。
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(instanceProvider).current;
    return Scaffold(
      appBar: AppBar(title: const Text('更多')),
      body: ListView(
        children: [
          if (current != null)
            ListTile(
              leading: const Icon(Icons.dns),
              title: Text(current.name),
              subtitle: Text('${current.normalizedBaseUrl} · ${current.username}'),
            ),
          const Divider(),
          _item(context, Icons.monitor_heart_outlined, '系统状态'),
          _item(context, Icons.cable, '连接器'),
          _item(context, Icons.model_training, '模型'),
          _item(context, Icons.record_voice_over, '语音'),
          _item(context, Icons.extension, '插件'),
          _item(context, Icons.manage_accounts, '用户管理'),
          _item(context, Icons.settings, '设置'),
          const Divider(),
          _item(context, Icons.swap_horiz, '切换实例'),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('退出登录'),
            onTap: () async {
              await _logout(context, ref);
            },
          ),
        ],
      ),
    );
  }

  Widget _item(BuildContext context, IconData icon, String label) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$label 将在后续版本提供')),
        );
      },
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
