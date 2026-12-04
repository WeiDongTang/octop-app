import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// 主题模式枚举。
enum AppThemeMode {
  light,
  dark,
  system,
}

/// 主题状态：默认浅色。
class ThemeState {
  final AppThemeMode mode;

  const ThemeState(this.mode);

  ThemeMode get themeMode {
    switch (mode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }

  ThemeState copyWith(AppThemeMode mode) => ThemeState(mode);
}

const _boxName = 'octop_settings';
const _themeKey = 'theme_mode';

/// 主题状态提供者。
final themeProvider =
    StateNotifierProvider<ThemeNotifier, ThemeState>((ref) {
  return ThemeNotifier();
});

class ThemeNotifier extends StateNotifier<ThemeState> {
  ThemeNotifier() : super(const ThemeState(AppThemeMode.light)) {
    _load();
  }

  Future<void> _load() async {
    try {
      final box = await Hive.openBox(_boxName);
      final saved = box.get(_themeKey) as String?;
      if (saved != null) {
        state = ThemeState(_parse(saved));
      }
    } catch (_) {}
  }

  AppThemeMode _parse(String s) {
    switch (s) {
      case 'dark':
        return AppThemeMode.dark;
      case 'system':
        return AppThemeMode.system;
      default:
        return AppThemeMode.light;
    }
  }

  Future<void> setMode(AppThemeMode mode) async {
    state = ThemeState(mode);
    try {
      final box = await Hive.openBox(_boxName);
      await box.put(_themeKey, mode.name);
    } catch (_) {}
  }

  /// 切换明暗（在 light 和 dark 之间）。
  Future<void> toggle() async {
    final next = state.mode == AppThemeMode.dark
        ? AppThemeMode.light
        : AppThemeMode.dark;
    await setMode(next);
  }
}
