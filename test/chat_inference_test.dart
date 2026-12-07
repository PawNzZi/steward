import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:steward/data/mock_data.dart';
import 'package:steward/main.dart';
import 'package:steward/models/domain.dart';
import 'package:steward/pages/chat_page.dart';
import 'package:steward/services/llm_engine.dart';
import 'package:steward/services/model_storage.dart';
import 'package:steward/state/app_state.dart';

/// 假引擎：按 [pieces] 依次吐字，可指定失败。
class FakeLlmEngine implements LlmEngine {
  FakeLlmEngine(
    this.pieces, {
    this.failWith,
    this.delay = const Duration(milliseconds: 20),
  });

  final List<String> pieces;
  final Object? failWith;
  final Duration delay;

  int calls = 0;
  bool canceled = false;
  LlmRequest? lastRequest;

  @override
  String? get loadedPath => null;

  @override
  Stream<String> generate(LlmRequest request) async* {
    calls++;
    lastRequest = request;
    if (failWith != null) throw failWith!;
    for (final piece in pieces) {
      await Future<void>.delayed(delay);
      if (canceled) return;
      yield piece;
    }
  }

  @override
  Future<void> cancel() async {
    canceled = true;
  }

  @override
  Future<void> dispose() async {}
}

ModelStore storeWithStatuses(ModelStatus status) => ModelStore(
      [
        for (final m in MockData.models())
          LocalModel(
            id: m.id,
            name: m.name,
            quant: m.quant,
            sizeMb: m.sizeMb,
            status: status,
            repoId: m.repoId,
            filename: m.filename,
            contextLength: m.contextLength,
            description: m.description,
          ),
      ],
      storage: MemoryModelStorage(),
    );

Future<void> pumpChat(
  WidgetTester tester, {
  required LlmEngine engine,
  ModelStore? models,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    LiquidGlassWidgets.wrap(
      adaptiveQuality: false,
      child: StewardApp(llmEngine: engine, modelStore: models),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> sendText(WidgetTester tester, String text) async {
  final field = find.descendant(
    of: find.byType(GlassTextField),
    matching: find.byType(EditableText),
  );
  await tester.enterText(field, text);
  await tester.pump();
  await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
  await tester.pump();
}

void main() {
  testWidgets('有可用模型：流式生成的内容逐段追加到助手消息', (tester) async {
    final engine = FakeLlmEngine(['你好', '，我是', '本地模型。']);
    await pumpChat(tester, engine: engine);

    final store = AppState.of(tester.element(find.byType(ChatPage)))
        .conversations;
    final convId = store.currentId;
    final before = store.messagesOf(convId).length;

    await sendText(tester, '介绍一下你自己');
    await tester.pump(const Duration(milliseconds: 30));

    // 第一段已经出现，说明不是等全部生成完才一次性显示。
    expect(store.messagesOf(convId).length, before + 2);
    expect(store.messagesOf(convId).last.text, '你好');

    await tester.pumpAndSettle();
    expect(store.messagesOf(convId).last.text, '你好，我是本地模型。');
    expect(engine.calls, 1);

    // 送给模型的历史里带上系统提示和本次输入。
    expect(engine.lastRequest!.systemPrompt, isNotEmpty);
    expect(engine.lastRequest!.messages.last.text, '介绍一下你自己');
  });

  testWidgets('没有可用模型：给出可操作的提示，不崩', (tester) async {
    final engine = FakeLlmEngine(['不会走到这里']);
    await pumpChat(
      tester,
      engine: engine,
      models: storeWithStatuses(ModelStatus.notDownloaded),
    );

    final store = AppState.of(tester.element(find.byType(ChatPage)))
        .conversations;
    final convId = store.currentId;

    await sendText(tester, '你好');
    await tester.pumpAndSettle();

    final last = store.messagesOf(convId).last;
    expect(last.role, ChatRole.assistant);
    expect(last.text, contains('还没有可用的本地模型'));
    expect(engine.calls, 0);
  });

  testWidgets('推理失败：错误信息进入对话，界面可继续使用', (tester) async {
    final engine = FakeLlmEngine(
      const [],
      failWith: const LlmUnavailable('模型文件不存在，去「设置 → 模型管理」重新下载一个模型。'),
    );
    await pumpChat(tester, engine: engine);

    final store = AppState.of(tester.element(find.byType(ChatPage)))
        .conversations;
    final convId = store.currentId;

    await sendText(tester, '你好');
    await tester.pumpAndSettle();

    expect(store.messagesOf(convId).last.text, contains('模型文件不存在'));
    // 失败后还能继续输入（busy 已复位）。
    expect(find.byIcon(CupertinoIcons.arrow_up), findsOneWidget);
  });

  testWidgets('生成中点停止：保留已生成的部分', (tester) async {
    final engine = FakeLlmEngine(
      ['第一段', '第二段', '第三段'],
      delay: const Duration(milliseconds: 100),
    );
    await pumpChat(tester, engine: engine);

    final store = AppState.of(tester.element(find.byType(ChatPage)))
        .conversations;
    final convId = store.currentId;

    await sendText(tester, '写长一点');
    await tester.pump(const Duration(milliseconds: 120));
    expect(engine.canceled, isFalse);

    // 生成中，按钮变成停止。
    await tester.tap(find.byIcon(CupertinoIcons.stop));
    await tester.pumpAndSettle();

    expect(engine.canceled, isTrue);
    expect(store.messagesOf(convId).last.text, '第一段');
  });
}
