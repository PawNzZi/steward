import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'pages/chat_page.dart';
import 'pages/settings_page.dart';
import 'pages/skills_page.dart';
import 'pages/sms_page.dart';
import 'pages/tasks_page.dart';
import 'state/app_state.dart';
import 'widgets/common.dart';

/// 应用外壳：五个 Tab + 液态玻璃标签栏。
///
/// 数据层（[AppState]）不在这里创建 —— 它必须比 `MaterialApp` 和根
/// Navigator 更靠上，否则 `Navigator.push` 打开的二级页读不到 store。
/// 见 `main.dart` 的 `_StewardAppState`。
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialIndex = 0});

  /// 初始选中的 Tab（预览 / 测试时用）。
  final int initialIndex;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _index = widget.initialIndex;

  static const _pages = <Widget>[
    ChatPage(),
    TasksPage(),
    SkillsPage(),
    SmsPage(),
    SettingsPage(),
  ];

  void _switchTab(int i) {
    if (i == _index) return;
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    return TabShell(
      // 原生 UITabBarController：iOS 26 上由 UIKit 绘制玻璃，零额外 Dart 绘制开销。
      bottomBar: GlassTabBar.bottom(
        selectedIndex: _index,
        onTabSelected: _switchTab,
        tabs: const [
          GlassTab(
            icon: Icon(CupertinoIcons.chat_bubble),
            activeIcon: Icon(CupertinoIcons.chat_bubble_fill),
            label: '对话',
          ),
          GlassTab(
            icon: Icon(CupertinoIcons.checkmark_square),
            activeIcon: Icon(CupertinoIcons.checkmark_square_fill),
            label: '任务',
          ),
          GlassTab(
            icon: Icon(CupertinoIcons.square_grid_2x2),
            label: '技能',
          ),
          GlassTab(
            icon: Icon(CupertinoIcons.shield),
            activeIcon: Icon(CupertinoIcons.shield_fill),
            label: '拦截',
          ),
          GlassTab(
            icon: Icon(CupertinoIcons.gear),
            label: '设置',
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < _pages.length; i++)
            // 五个 Tab 页各自带一条 CupertinoNavigationBar，而它的 Hero 用的是
            // 「当前 Navigator 的默认 tag」——IndexedStack 会把所有页面同时挂在
            // 同一棵子树里，于是同一个 tag 出现 4~5 次。push 二级页时 Hero 检查
            // 会抛 "multiple heroes that share the same tag"（debug 直接红屏）。
            // 只有当前可见的 Tab 才需要参与 Hero 动画。
            HeroMode(enabled: i == _index, child: _pages[i]),
        ],
      ),
    );
  }
}
