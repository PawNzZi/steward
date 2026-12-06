import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../theme/app_theme.dart';
import 'format_utils.dart';

/// iOS 26 原生液态玻璃组件封装。
///
/// 设计原则（Apple Liquid Glass 指南）：
/// - 玻璃只用于「导航 / 控制层」：导航栏、标签栏、悬浮控件、弹层；
/// - 列表内容用不透明表面，保证可读性，也不增 GPU 开销；
/// - 所有 `Glass*` 组件在 iOS 26+ 走原生 UIKit，低版本自动降级为系统标准外观。
///
/// 性能上限：每屏 1–2 个玻璃元素，不要放进列表行里。

// ─────────────────────────────── 导航外壳 ───────────────────────────────

/// 页面骨架。
///
/// 二级页统一走 `CupertinoPageScaffold`：它是 iOS 原生导航结构，
/// 自动处理返回按钮、左右滑动返回，并且**顶栏不透明时 body 自动让出高度**，
/// 不会出现「内容被顶栏吃掉 / 整页空白」的问题。
///
/// 根页面（带标签栏的五个 Tab）用 [TabShell]，它保留液态玻璃标签栏。
class GlassShell extends StatelessWidget {
  const GlassShell({
    super.key,
    required this.body,
    this.title,
    this.actions = const [],
    this.trailing,
    this.bgColor,
  });

  /// 页面标题。为 null 时不显示顶栏。
  final String? title;

  /// 顶栏右侧按钮。
  final List<Widget> actions;

  /// 直接替换右侧区域（优先级高于 [actions]）。
  final Widget? trailing;

  final Widget body;

  /// 页面背景色，默认取主题的 surface。
  final Color? bgColor;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = bgColor ??
        (dark ? AppColors.surfaceDark : AppColors.surfaceLight);

    final trailingWidget = trailing ??
        (actions.isEmpty
            ? null
            : Row(mainAxisSize: MainAxisSize.min, children: actions));

    return CupertinoPageScaffold(
      backgroundColor: bg,
      navigationBar: title == null
          ? null
          : CupertinoNavigationBar(
              backgroundColor: bg,
              brightness: dark ? Brightness.dark : Brightness.light,
              border: dark
                  ? const Border(bottom: BorderSide(color: Color(0xFF2C2C2E)))
                  : const Border(
                      bottom: BorderSide(color: Color(0xFFE5E5EA))),
              middle: Text(
                title!,
                style: AppText.subtitle(context).copyWith(fontSize: 17),
              ),
              trailing: trailingWidget,
            ),
      child: Material(
        color: bg,
        child: body,
      ),
    );
  }
}

/// 根页面骨架：保留 iOS 26 液态玻璃标签栏和玻璃顶栏。
class TabShell extends StatelessWidget {
  const TabShell({
    super.key,
    required this.body,
    this.appBar,
    this.bottomBar,
    this.overlays = const [],
    this.bottomInset = 0,
    this.extendBody = true,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomBar;

  /// 浮在 body 之上的控件（如输入框）。
  final List<Widget> overlays;

  /// 悬浮控件需要让出的底部高度（标签栏 + 安全区）。
  final double bottomInset;

  /// 是否让 body 铺满全屏、从顶栏/标签栏下方穿过。
  ///
  /// `GlassScaffold` 的默认值是 `true`，此时 body 是一个
  /// `Positioned.fill`，**不会**自动给顶栏让位 —— 页面必须自己在滚动视图
  /// 的 padding 里加上「状态栏 + 顶栏高度」。页面 body 不自带这种补偿时
  /// （例如整块 Column / 表单 / 聊天布局），必须传 `false`，让 scaffold
  /// 把 body 精确摆在顶栏下沿和标签栏上沿之间。
  final bool extendBody;

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      background: GlassWallpaper(),
      statusBarStyle: GlassStatusBarStyle.auto,
      extendBody: extendBody,
      appBar: appBar,
      bottomBar: bottomBar,
      body: body,
      bodyOverlays: overlays.isEmpty
          ? null
          : [
              for (final o in overlays)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: bottomInset,
                  child: o,
                ),
            ],
    );
  }
}

/// body 需要自己让出的顶部高度（状态栏）。
///
/// 仅在 `GlassScaffold(extendBody: true)` 且页面没有顶栏、body 直接铺到屏幕
/// 顶端时才需要它（body 是一个 `Positioned.fill`，状态栏会盖住内容）。
/// 有顶栏的页面请用 `extendBody: false`，scaffold 会自动把 body 摆到顶栏
/// 下沿；[CupertinoPageScaffold] 同理不需要。
double topSafeInset(BuildContext context, {double extra = 0}) =>
    MediaQuery.paddingOf(context).top + extra;

/// 二级页列表的通用内边距。
///
/// `CupertinoPageScaffold` 已经为顶栏让出了高度（opaque 顶栏会直接下移
/// body），所以这里只需要常规留白；底部留出安全区，避免最后一行被
/// 悬浮标签栏/home indicator 压住。
EdgeInsets pageInsets(BuildContext context) => EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.md,
      AppSpacing.lg,
      AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
    );

/// 壁纸底：玻璃只有采样到有内容的东西才有质感。
class GlassWallpaper extends StatelessWidget {
  const GlassWallpaper({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF0B0C0E), Color(0xFF14161A), Color(0xFF0E1218)]
              : const [Color(0xFFF2F4F7), Color(0xFFE9EEF5), Color(0xFFF7F2EC)],
        ),
      ),
    );
  }
}

// ─────────────────────────────── 内容卡片 ───────────────────────────────

class ContentCard extends StatelessWidget {
  const ContentCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = color ??
        (dark ? AppColors.surfaceDark : AppColors.surfaceLight);
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        onTap: onTap,
        child: content,
      ),
    );
  }
}

// ─────────────────────────────── 标签 ───────────────────────────────

class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.background,
    this.dense = false,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final Color? background;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = color ?? (dark ? AppColors.textMuted : AppColors.inkMuted);
    final bg =
        background ?? (dark ? AppColors.surfaceDarkAlt : const Color(0x14000000));
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 11 : 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: dense ? 11 : 12,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(
    this.label, {
    super.key,
    required this.color,
    this.icon,
    this.dense = true,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Pill(
      label: label,
      icon: icon,
      dense: dense,
      color: color,
      background: color.withValues(alpha: 0.15),
    );
  }
}

// ─────────────────────────────── 布局件 ───────────────────────────────

class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
          left: 4, right: 4, bottom: AppSpacing.sm, top: AppSpacing.xs),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: AppText.label(context)
                .copyWith(fontSize: 12, letterSpacing: 0.6),
          ),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 6),
        ],
      ),
    );
  }
}

class MeterBar extends StatelessWidget {
  const MeterBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 4,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        backgroundColor:
            dark ? AppColors.surfaceDarkAlt : const Color(0xFFE5E5EA),
        valueColor: AlwaysStoppedAnimation(color),
      ),
    );
  }
}

class EmptyHint extends StatelessWidget {
  const EmptyHint({
    super.key,
    required this.text,
    this.icon = CupertinoIcons.tray,
  });

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
      child: Column(
        children: [
          Icon(icon, size: 32, color: AppText.caption(context).color),
          const SizedBox(height: AppSpacing.md),
          Text(text,
              style: AppText.bodyMuted(context), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ─────────────────────────────── 原生控件快捷方式 ───────────────────────────────

/// 原生液体玻璃图标按钮（iOS 26 的 `UIButton` glass configuration）。
Widget glassIcon({
  required IconData icon,
  required VoidCallback onPressed,
  double size = 44,
}) {
  return GlassIconButton(icon: Icon(icon), onPressed: onPressed, size: size);
}

/// 原生液体玻璃主操作按钮。
Widget glassPrimaryButton({
  required String label,
  required VoidCallback onTap,
  IconData? icon,
}) {
  return GlassButton.custom(
    surfaceStyle: GlassSurfaceStyle.solid,
    color: AppColors.accentDeep,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 6),
          ],
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    ),
  );
}

/// 原生液体玻璃开关（`UISwitch`）。
///
/// 原生视图按系统字体渲染，会比 Flutter 文字大一圈；这里包一层
/// `MediaQuery`（textScaler 固定 1.0、无粗体加重），让开关不被系统字号放大。
Widget glassSwitch({
  required bool value,
  required ValueChanged<bool> onChanged,
}) =>
    MediaQuery.withClampedTextScaling(
      minScaleFactor: 1.0,
      maxScaleFactor: 1.0,
      child: GlassSwitch(value: value, onChanged: onChanged),
    );

/// 原生弹层。
Future<void> showGlassSheet(
  BuildContext context,
  Widget child,
) {
  return GlassModalSheet.show(
    context: context,
    surfaceStyle: GlassSurfaceStyle.solid,
    builder: (_) => child,
  );
}

/// 原生提示。
void showGlassToast(BuildContext context, String message) {
  GlassToast.show(context, message: message);
}

/// 原生确认对话框。
Future<void> showGlassConfirm({
  required BuildContext context,
  required String title,
  String? message,
  required String actionLabel,
  required VoidCallback onConfirm,
  bool destructive = true,
}) {
  return showGlassConfirmationDialog<void>(
    context: context,
    title: title,
    message: message,
    actions: [
      GlassConfirmationDialogAction(
        label: actionLabel,
        isDestructive: destructive,
        onPressed: onConfirm,
      ),
    ],
    showCancelButton: true,
  );
}

/// 便于页面统一引用的时间格式化。
String clockLabel(DateTime t) => formatClock(t);
