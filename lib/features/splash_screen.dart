import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// 启动页（Splash）：展示品牌标识，加载实例后进入主界面。
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 品牌图标：iOS 风格圆角方块。
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: kAppleBlue,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.hub_rounded,
                size: 48,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Octop',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '自托管 AI 助手',
              style: TextStyle(
                fontSize: 14,
                color: scheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
