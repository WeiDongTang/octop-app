import 'package:flutter/material.dart';

/// Apple 风格设计语言（iOS Human Interface Guidelines）。
///
/// 核心特征：
/// - SF 风格排版：大标题、克制字重、清晰层级
/// - 大圆角：卡片 16-20px，按钮胶囊形
/// - 清爽配色：iOS 系统蓝 #007AFF，柔和填充色
/// - 无边框卡片：用浅灰填充区分层次
/// - 层次分明的半透明背景

/// iOS 系统色。
const Color kAppleBlue = Color(0xFF007AFF);
const Color kAppleGreen = Color(0xFF34C759);
const Color kAppleRed = Color(0xFFFF3B30);
const Color kAppleOrange = Color(0xFFFF9500);
const Color kAppleGray = Color(0xFF8E8E93);

/// 暗色模式背景层次（iOS dark）。
const Color kDarkBg = Color(0xFF000000); // 系统黑底
const Color kDarkGroupedBg = Color(0xFF1C1C1E); // 分组背景
const Color kDarkCard = Color(0xFF2C2C2E); // 卡片填充
const Color kDarkCardElevated = Color(0xFF3A3A3C); // 高一级填充
const Color kDarkSeparator = Color(0xFF38383A); // 分隔线

/// 亮色模式背景层次（iOS light）。
const Color kLightGroupedBg = Color(0xFFF2F2F7); // 分组背景
const Color kLightCard = Color(0xFFFFFFFF); // 卡片填充
const Color kLightSeparator = Color(0xFFE5E5EA); // 分隔线

ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kAppleBlue,
    brightness: Brightness.light,
  ).copyWith(
    primary: kAppleBlue,
    surface: kLightCard,
    surfaceContainerHighest: const Color(0xFFF2F2F7),
    outlineVariant: kLightSeparator,
  );
  return _base(scheme, Brightness.light);
}

ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kAppleBlue,
    brightness: Brightness.dark,
  ).copyWith(
    primary: kAppleBlue,
    surface: kDarkCard,
    surfaceContainerHighest: kDarkCardElevated,
    onSurface: const Color(0xFFF2F2F7),
    outlineVariant: kDarkSeparator,
  );
  return _base(scheme, Brightness.dark);
}

ThemeData _base(ColorScheme scheme, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final scaffoldBg = isDark ? kDarkGroupedBg : kLightGroupedBg;

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scaffoldBg,
    brightness: brightness,

    // 导航栏：大标题风格，无阴影、半透明。
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: scheme.onSurface,
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
        letterSpacing: -0.2,
      ),
    ),

    // 卡片：大圆角、无边框、柔和填充。
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),

    // 输入框：胶囊圆角、无边框填充。
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),

    // 按钮：胶囊形。
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        side: BorderSide(color: scheme.primary, width: 1),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
    ),

    // 开关：iOS 风格。
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? kAppleGreen
            : scheme.outlineVariant,
      ),
    ),

    // 底部导航栏：半透明 + 无阴影。
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isDark ? kDarkCard : kLightCard,
      elevation: 0,
      height: 82,
      indicatorColor: scheme.primary.withValues(alpha: 0.15),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : kAppleGray,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : kAppleGray,
          size: 24,
        ),
      ),
    ),

    // 列表分割线。
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 0.5,
      space: 0.5,
    ),

    // 圆角进度指示。
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
    ),

    // 下拉框。
    dropdownMenuTheme: DropdownMenuThemeData(
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    ),

    // 浮动按钮：圆形、胶囊蓝。
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
    ),

    // 全局字体字重克制，接近 SF。
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      titleLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleMedium: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      bodyMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.1,
      ),
      bodySmall: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: kAppleGray,
      ),
      labelMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: kAppleGray,
      ),
    ),
  );
}
