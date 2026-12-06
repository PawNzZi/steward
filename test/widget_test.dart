import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:steward/main.dart';
import 'package:steward/models/domain.dart';
import 'package:steward/pages/detail/conversation_list_page.dart';
import 'package:steward/pages/detail/health_report_page.dart';
import 'package:steward/pages/detail/mcp_servers_page.dart';
import 'package:steward/pages/detail/model_manager_page.dart';
import 'package:steward/pages/detail/sms_records_page.dart';
import 'package:steward/pages/detail/sms_rules_page.dart';
import 'package:steward/state/app_state.dart';
import 'package:steward/widgets/model_status_bar.dart';

/// iPhone 13 尺寸 + 刘海/底部安全区，尽量接近真机。
Future<void> pumpSteward(WidgetTester tester, {int tab = 0}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    LiquidGlassWidgets.wrap(
      adaptiveQuality: false,
      child: StewardApp(initialTab: tab),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('AppState 必须在根 Navigator 之上，二级页才读得到 store',
      (tester) async {
    await pumpSteward(tester);

    expect(
      find.ancestor(
        of: find.byType(Navigator),
        matching: find.byType(AppState),
      ),
      findsWidgets,
      reason: 'AppState 若在 AppShell 内部，push 出来的二级页会拿不到 store',
    );
  });

  // 五个根 Tab：都要能正常渲染，内容不被顶栏/标签栏吃掉。
  const tabs = <(int, String)>[
    (0, 'Steward'),
    (1, '任务与提醒'),
    (2, '技能库'),
    (3, '短信拦截'),
    (4, '设置'),
  ];

  for (final (index, title) in tabs) {
    testWidgets('根页面「$title」正常渲染', (tester) async {
      await pumpSteward(tester, tab: index);
      expect(tester.takeException(), isNull);
      expect(find.text(title), findsWidgets);
    });
  }

  // 二级页：全部走真实的 Navigator.push 路径，逐页确认不再整屏灰。
  final detailPages = <String, Widget>{
    '拦截规则': const SmsRulesPage(),
    '拦截记录': const SmsRecordsPage(),
    '模型管理': const ModelManagerPage(),
    'MCP 服务器': const McpServersPage(),
    '对话记录': const ConversationListPage(),
    '健康周报': const HealthReportPage(),
  };

  for (final entry in detailPages.entries) {
    testWidgets('二级页「${entry.key}」不抛异常且有内容', (tester) async {
      await pumpSteward(tester);

      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => entry.value),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(entry.key), findsWidgets);
    });
  }

  testWidgets('对话页内容从顶栏下方开始，不遮挡标题栏', (tester) async {
    await pumpSteward(tester);

    expect(find.text('Steward'), findsOneWidget);

    final barBottom = tester.getBottomLeft(find.text('Steward')).dy;
    // 顶栏标题在栏内，状态条必须在它下面（再留一点间距）。
    final statusBarTop = tester.getTopLeft(find.byType(ModelStatusBar)).dy;
    final statusBarBottom = tester.getBottomLeft(find.byType(ModelStatusBar)).dy;

    expect(statusBarTop, greaterThan(barBottom),
        reason: '模型状态条被顶栏盖住了，说明 body 没有让出顶栏高度');
    expect(statusBarBottom, greaterThan(statusBarTop));
  });

  testWidgets('页面文本不继承 MaterialApp 的兜底样式（黄色双下划线）',
      (tester) async {
    await pumpSteward(tester);

    // 对话页里不在 Material 卡片内的普通文本，最容易被兜底样式污染。
    final context = tester.element(find.text('管家').first);
    final style = DefaultTextStyle.of(context).style;

    expect(style.decoration, isNot(TextDecoration.underline),
        reason: '文本继承了 material/app.dart 的 _errorTextStyle');
    expect(style.decorationStyle, isNot(TextDecorationStyle.double));
    expect(style.decorationColor, isNot(const Color(0xFFFFFF00)));
  });

  test('conversation store creates, renames and deletes', () {
    final store = ConversationStore([
      Conversation(
        id: 'c1',
        title: '第一个对话',
        updatedAt: DateTime.now(),
        messages: const [],
      ),
    ]);

    expect(store.items, hasLength(1));

    final created = store.create();
    expect(store.items, hasLength(2));

    store.rename(created.id, '新标题');
    expect(store.items.first.title, '新标题');

    store.delete(created.id);
    expect(store.items, hasLength(1));
    expect(store.currentId, 'c1');
  });
}
