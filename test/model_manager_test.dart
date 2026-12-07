import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:steward/main.dart';
import 'package:steward/data/mock_data.dart';
import 'package:steward/models/domain.dart';
import 'package:steward/pages/detail/model_manager_page.dart';
import 'package:steward/services/model_downloader.dart';
import 'package:steward/services/model_storage.dart';
import 'package:steward/state/app_state.dart';

/// 假下载器：按固定节奏「下载」[chunks] 块，支持取消，不碰网络也不碰磁盘。
class FakeModelDownloader implements ModelDownloader {
  FakeModelDownloader({
    this.chunks = 5,
    this.chunkDelay = const Duration(milliseconds: 80),
    this.failWith,
  });

  final int chunks;
  final Duration chunkDelay;
  final Object? failWith;

  int calls = 0;

  /// 记录每次请求的地址，用来验证镜像回退。
  final List<String> urls = [];

  /// 模拟国内直连 HuggingFace 失败。
  bool failOnHuggingFace = false;

  @override
  Future<int> download({
    required String url,
    required File target,
    required CancelToken cancel,
    DownloadProgress? onProgress,
    String? expectedSha256,
  }) async {
    calls++;
    urls.add(url);
    if (failOnHuggingFace && url.contains('huggingface.co')) {
      throw const SocketException('模拟：直连被重置');
    }
    var written = 0;
    for (var i = 0; i < chunks; i++) {
      await Future<void>.delayed(chunkDelay);
      if (failWith != null && i == 1) throw failWith!;
      if (cancel.isCanceled) throw const DownloadCanceled();
      written += 4096;
      onProgress?.call(written, chunks * 4096);
    }
    return written;
  }
}

/// 打开「设置 → 模型管理」并滚到模型库。
Future<ModelStore> openModelManager(
  WidgetTester tester, {
  required ModelDownloader downloader,
  required ModelFileStore storage,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    LiquidGlassWidgets.wrap(
      adaptiveQuality: false,
      child: StewardApp(modelDownloader: downloader, modelStorage: storage),
    ),
  );
  await tester.pumpAndSettle();

  tester.state<NavigatorState>(find.byType(Navigator)).push(
        MaterialPageRoute<void>(builder: (_) => const ModelManagerPage()),
      );
  await tester.pumpAndSettle();

  final store =
      AppState.of(tester.element(find.byType(ModelManagerPage))).models;
  for (var i = 0; i < 6; i++) {
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
  }
  return store;
}

void main() {
  late MemoryModelStorage storage;

  setUp(() {
    storage = MemoryModelStorage();
  });

  testWidgets('点下载：进度留在原卡片里，不跳到「已下载」', (tester) async {
    final store = await openModelManager(
      tester,
      downloader: FakeModelDownloader(),
      storage: storage,
    );
    final readyBefore = store.downloaded.length;

    expect(find.text('下载'), findsNWidgets(2));

    await tester.tap(find.text('下载').first);
    await tester.pump(const Duration(milliseconds: 200));

    expect(store.byId('lm4')!.status, ModelStatus.downloading);
    expect(store.byId('lm4')!.progress, greaterThan(0));
    expect(find.text('暂停'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
    expect(find.text('下载'), findsOneWidget);
    expect(store.downloaded.length, readyBefore);

    // 收尾：暂停，停掉定时器。
    await tester.tap(find.text('暂停'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(store.byId('lm4')!.status, ModelStatus.paused);
  });

  testWidgets('暂停 → 继续 → 下载完成', (tester) async {
    final store = await openModelManager(
      tester,
      downloader: FakeModelDownloader(
          chunkDelay: const Duration(milliseconds: 60)),
      storage: storage,
    );

    await tester.tap(find.text('下载').first);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.text('暂停'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(store.byId('lm4')!.status, ModelStatus.paused);
    expect(store.downloaded.any((m) => m.id == 'lm4'), isFalse);
    expect(store.pending.any((m) => m.id == 'lm4'), isTrue);
    expect(find.text('继续'), findsOneWidget);

    await tester.tap(find.text('继续'));
    // 5 块 × 60ms，留足余量。
    await tester.pump(const Duration(milliseconds: 500));

    expect(store.byId('lm4')!.status, ModelStatus.ready);
    expect(store.byId('lm4')!.progress, 1);
    expect(store.downloaded.any((m) => m.id == 'lm4'), isTrue);
    expect(find.text('下载'), findsOneWidget);
  });

  testWidgets('取消：回到可重新下载的状态', (tester) async {
    final store = await openModelManager(
      tester,
      downloader: FakeModelDownloader(),
      storage: storage,
    );

    await tester.tap(find.text('下载').first);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.text('取消'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(store.byId('lm4')!.status, ModelStatus.notDownloaded);
    expect(store.byId('lm4')!.progress, 0);
    expect(find.text('下载'), findsNWidgets(2));
  });

  testWidgets('下载失败：显示原因和「重试」', (tester) async {
    // 404 不是网络层失败，不该走镜像回退。
    final downloader = FakeModelDownloader(
      failWith: const HttpException('HTTP 404：文件不存在'),
    );
    final store = await openModelManager(
      tester,
      downloader: downloader,
      storage: storage,
    );

    await tester.tap(find.text('下载').first);
    await tester.pump(const Duration(milliseconds: 300));

    expect(store.byId('lm4')!.status, ModelStatus.error);
    expect(store.byId('lm4')!.errorMessage, isNotEmpty);
    expect(find.text('重试'), findsOneWidget);
    expect(find.textContaining('404'), findsWidgets);
    expect(downloader.calls, 1);
  });

  test('ModelStore：下载中/暂停都不算「已下载」', () async {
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
    ], storage: MemoryModelStorage());

    expect(store.downloaded.map((m) => m.id), ['a']);
    expect(store.pending.map((m) => m.id), ['b']);

    store.pause('b');
    expect(store.downloaded.map((m) => m.id), ['a']);
    expect(store.pending.map((m) => m.id), ['b']);

    await store.remove('b');
    expect(store.byId('b')!.status, ModelStatus.notDownloaded);
    expect(store.byId('b')!.progress, 0);
  });

  test('下载完成后，当前模型若没有文件则切到刚下完的', () async {
    final storage = MemoryModelStorage();
    final store = ModelStore(
      MockData.models(),
      downloader: FakeModelDownloader(chunkDelay: const Duration(milliseconds: 1)),
      storage: storage,
    );
    // 种子数据把 lm1 标成 ready，但磁盘上没有文件。
    expect(store.active.id, 'lm1');

    await store.download('lm4');

    expect(store.byId('lm4')!.status, ModelStatus.ready);
    expect(store.active.id, 'lm4');
  });

  test('直连 HuggingFace 失败时自动回退 hf-mirror', () async {
    final downloader = FakeModelDownloader(
      chunkDelay: const Duration(milliseconds: 1),
    )..failOnHuggingFace = true;
    final store = ModelStore(
      MockData.models(),
      downloader: downloader,
      storage: MemoryModelStorage(),
    );

    await store.download('lm4');

    expect(downloader.urls, hasLength(2));
    expect(downloader.urls.first, contains('huggingface.co'));
    expect(downloader.urls.last, contains('hf-mirror.com'));
    expect(store.byId('lm4')!.status, ModelStatus.ready);
  });
}
