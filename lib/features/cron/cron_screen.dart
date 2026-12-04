import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 定时任务界面（M2 完善，M1 先搭骨架）。
class CronScreen extends ConsumerWidget {
  const CronScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('定时任务')),
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.schedule, size: 48),
            SizedBox(height: 12),
            Text('定时任务功能将在下一版本提供'),
          ],
        ),
      ),
    );
  }
}
