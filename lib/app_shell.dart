import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'data/mock_data.dart';
import 'pages/chat_page.dart';
import 'pages/settings_page.dart';
import 'pages/skills_page.dart';
import 'pages/sms_page.dart';
import 'pages/tasks_page.dart';
import 'state/app_state.dart';
import 'widgets/common.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final ConversationStore _conversations =
      ConversationStore(MockData.conversations());
  late final ModelStore _models = ModelStore(MockData.models());
  late final SkillStore _skills = SkillStore(MockData.skills());
  late final SmsStore _sms = SmsStore(
    rules: MockData.blockRules(),
    records: MockData.smsRecords(),
  );

  int _index = 0;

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
    return AppState(
      conversations: _conversations,
      models: _models,
      skills: _skills,
      sms: _sms,
      child: GlassShell(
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
        body: IndexedStack(index: _index, children: _pages),
      ),
    );
  }
}
