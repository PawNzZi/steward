import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:steward/main.dart';
import 'package:steward/models/domain.dart';
import 'package:steward/pages/detail/model_manager_page.dart';
import 'package:steward/state/app_state.dart';

/// 打开「设置 → 模型管理」并滚到模型库。
Future<ModelStore> openModelManager(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    LiquidGlassWidgets.wrap(
      adaptiveQuality: false,
      child: const StewardApp(),
    ),
  );
  await tester.pumpAndSettle();

  tester.state<NavigatorState>(find.byType(Navigator)).push(
        MaterialPageRoute<void>(builder: (_) => const ModelManagerPage()),
      );
  await tester.pumpAndSettle();

  final store = AppState.of(tester.element(find.byType(ModelManagerPage))).models;
  for (var i = 0; i < 6; i++) {
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
  }
  return store;
}

void main() {
  testWidgets('点下载：进度留在原卡片里，不跳到「已下载」', (tester) async {
    final store = await openModelManager(tester);
    final readyBefore = store.downloaded.length;

    expect(find.text('下载'), findsNWidgets(2));

    await tester.tap(find.text('下载').first);
    await tester.pump(const Duration(milliseconds: 300));

    // 同一个卡片原地变成「下载中」，另一个模型还在，说明没有整块挪走。
    expect(store.byId('lm4')!.status, ModelStatus.downloading);
    expect(find.text('暂停'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
    expect(find.text('下载'), findsOneWidget);
    // 「已下载」只统计真正下完的模型。
    expect(store.downloaded.length, readyBefore);

    // 收尾：暂停，让模拟下载的定时器停下来。
    await tester.tap(find.text('暂停'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(store.byId('lm4')!.status, ModelStatus.paused);
  });

  testWidgets('暂停后卡片仍在，可以继续或取消', (tester) async {
    final store = await openModelManager(tester);

    await tester.tap(find.text('下载').first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('暂停'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(store.byId('lm4')!.status, ModelStatus.paused);

    // 暂停的模型既不在「已下载」里，也不能从模型库消失。
    expect(store.downloaded.any((m) => m.id == 'lm4'), isFalse);
    expect(store.pending.any((m) => m.id == 'lm4'), isTrue);
    expect(find.text('继续'), findsOneWidget);

    await tester.tap(find.text('继续'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(store.byId('lm4')!.status, ModelStatus.downloading);
    final progress = store.byId('lm4')!.progress;
    expect(progress, greaterThan(0));

    await tester.tap(find.text('取消'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(store.byId('lm4')!.status, ModelStatus.notDownloaded);
    expect(store.byId('lm4')!.progress, 0);
    expect(find.text('下载'), findsNWidgets(2));
  });

  test('ModelStore：下载中/暂停都不算「已下载」', () {
    final store = ModelStore([
      const LocalModel(
        id: 'a',
        name: 'A',
        quant: 'Q4_K_M',
        sizeMb: 100,
        status: ModelStatus.ready,
        repoId: 'x/a',
        filename: 'a.gguf',
      ),
      const LocalModel(
        id: 'b',
        name: 'B',
        quant: 'Q4_K_M',
        sizeMb: 100,
        status: ModelStatus.notDownloaded,
        repoId: 'x/b',
        filename: 'b.gguf',
      ),
    ]);

    expect(store.downloaded.map((m) => m.id), ['a']);
    expect(store.pending.map((m) => m.id), ['b']);

    store.pause('b');
    expect(store.downloaded.map((m) => m.id), ['a']);
    expect(store.pending.map((m) => m.id), ['b']);

    store.remove('b');
    expect(store.byId('b')!.status, ModelStatus.notDownloaded);
    expect(store.byId('b')!.progress, 0);
  });
}
