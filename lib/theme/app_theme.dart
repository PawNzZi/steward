import 'package:flutter/material.dart';

/// Steward 设计令牌。
///
/// 迁移到 iOS 26 Liquid Glass 后，颜色的角色变了：
/// - [bg]/[wallpaper] 只是玻璃后面的「底」，不再是主要视觉；
/// - 导航、按钮、输入、弹层交给自绘玻璃组件（liquid_glass_widgets）；
/// - 列表内容按 Apple 原生做法用 solid 表面，保证可读性。
class AppColors {
  AppColors._();

  // 背景（玻璃采样用的底）
  static const bg = Color(0xFF0B0C0E);
  static const bgLight = Color(0xFFF2F4F7);

  static const accent = Color(0xFFFF8A3D);
  static const accentDeep = Color(0xFFD95A0B);
  static const accentSoft = Color(0xFF3A2414);
  static const accentText = Color(0xFFFFB077);

  // 文本：浅色模式
  static const ink = Color(0xFF17191D);
  static const inkMuted = Color(0xFF66635E);

  // 文本：深色模式
  static const text = Color(0xFFF2F0EC);
  static const textMuted = Color(0xFF9A9EA8);
  static const textFaint = Color(0xFF6B7078);

  // 语义色
  static const success = Color(0xFF34C759);
  static const warning = Color(0xFFFF9F0A);
  static const danger = Color(0xFFFF3B30);
  static const info = Color(0xFF0A84FF);

  // 实心内容表面（不透明的 iOS systemGroupedBackground）
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceLightAlt = Color(0xFFF2F2F7);
  static const surfaceDark = Color(0xFF1C1C1E);
  static const surfaceDarkAlt = Color(0xFF2C2C2E);
}

class AppRadii {
  AppRadii._();
  static const xs = 6.0;
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 28.0;
  static const pill = 999.0;
}

class AppSpacing {
  AppSpacing._();
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bgLight,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.accentDeep,
        onPrimary: Colors.white,
        surface: AppColors.surfaceLight,
        onSurface: AppColors.ink,
        error: AppColors.danger,
      ),
      dividerColor: const Color(0xFFE5E5EA),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.accent,
        onPrimary: Colors.black,
        surface: AppColors.surfaceDark,
        onSurface: AppColors.text,
        error: AppColors.danger,
      ),
      dividerColor: const Color(0xFF38383A),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.surfaceDarkAlt,
        contentTextStyle: TextStyle(color: AppColors.text),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// 文本样式，按主题亮度取色。
class AppText {
  AppText._();

  static Color _t(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? AppColors.text : AppColors.ink;
  static Color _m(BuildContext c) => Theme.of(c).brightness == Brightness.dark
      ? AppColors.textMuted
      : AppColors.inkMuted;
  static Color _f(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? AppColors.textFaint : const Color(0xFF8E8E93);
  static Color accentOf(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? AppColors.accentText : AppColors.accentDeep;

  static TextStyle display(BuildContext c) =>
      TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.3, color: _t(c));
  static TextStyle title(BuildContext c) =>
      TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.3, color: _t(c));
  static TextStyle subtitle(BuildContext c) =>
      TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.3, color: _t(c));
  static TextStyle body(BuildContext c) =>
      TextStyle(fontSize: 15, fontWeight: FontWeight.w400, height: 1.6, color: _t(c));
  static TextStyle bodyMuted(BuildContext c) =>
      TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.55, color: _m(c));
  static TextStyle label(BuildContext c) =>
      TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.3, color: _m(c));
  static TextStyle caption(BuildContext c) =>
      TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.45, color: _f(c));
  static TextStyle mono(BuildContext c) =>
      TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.45,
        fontFamily: 'monospace',
        color: _m(c),
      );
}
