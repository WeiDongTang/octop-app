import 'package:flutter/material.dart';

/// 应用主题：Material 3 + 暗色优先。
/// AI 对话类应用在暗色下更沉浸，减少工作间灯光干扰。

const Color _seed = Color(0xFF5B8DEF); // 品牌蓝

ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: _seed);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    appBarTheme: const AppBarTheme(centerTitle: false, elevation: 0),
  );
}

ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: _seed,
    brightness: Brightness.dark,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFF101418),
    appBarTheme: const AppBarTheme(centerTitle: false, elevation: 0),
    cardTheme: const CardThemeData(
      color: Color(0xFF1A1F26),
      elevation: 0,
    ),
  );
}
