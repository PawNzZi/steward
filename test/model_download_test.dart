import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:steward/models/domain.dart';
import 'package:steward/services/model_downloader.dart';
import 'package:steward/services/model_storage.dart';
import 'package:steward/state/model_store.dart';

/// 用本地 HttpServer 模拟 HuggingFace 的 resolve 直链，验证真实下载逻辑：
/// 续传 / 服务端不认 Range / sha256 / 取消保留残片。
void main() {
  late HttpServer server;
  late Directory dir;
  late List<int> payload;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('steward-download-test');
    payload = List<int>.generate(300 * 1024, (i) => (i * 37) % 256);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  });

  tearDown(() async {
    await server.close(force: true);
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  String url(String path) => 'http://127.0.0.1:${server.port}$path';

  /// 支持 Range 的文件服务。
  Future<void> serveFile({bool ignoreRange = false, int? chunkDelayMs}) async {
    server.listen((request) async {
      final range = request.headers.value(HttpHeaders.rangeHeader);
      List<int> body;
      var status = HttpStatus.ok;
      if (range != null && !ignoreRange) {
        final start =
            int.parse(RegExp(r'bytes=(\d+)-').firstMatch(range)!.group(1)!);
        body = payload.sublist(start);
        status = HttpStatus.partialContent;
        request.response.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-${payload.length - 1}/${payload.length}',
        );
      } else {
        body = payload;
      }
      request.response.statusCode = status;
      request.response.headers.contentLength = body.length;
      if (chunkDelayMs == null) {
        request.response.add(body);
      } else {
        const chunk = 16 * 1024;
        for (var i = 0; i < body.length; i += chunk) {
          final end = (i + chunk < body.length) ? i + chunk : body.length;
          request.response.add(body.sublist(i, end));
          await request.response.flush();
          await Future<void>.delayed(Duration(milliseconds: chunkDelayMs));
        }
      }
      await request.response.close();
    });
  }

  test('完整下载：落盘内容一致、校验通过、没有残留 .part', () async {
    await serveFile();
    final storage = ModelStorage(Directory('${dir.path}/models'));
    final target = storage.fileFor(id: 'lm4', filename: 'm.gguf');
    final progress = <int>[];

    final bytes = await HttpModelDownloader().download(
      url: url('/resolve/main/m.gguf'),
      target: target,
      cancel: CancelToken(),
      expectedSha256: sha256.convert(payload).toString(),
      onProgress: (received, total) {
        progress.add(received);
        expect(total, payload.length);
      },
    );

    expect(bytes, payload.length);
    expect(await target.readAsBytes(), payload);
    expect(progress.first, 0);
    expect(progress.last, payload.length);
    expect(await File('${target.path}.part').exists(), isFalse);
  });

  test('断点续传：已有 .part 时只补后半段', () async {
    String? seenRange;
    server.listen((request) async {
      seenRange = request.headers.value(HttpHeaders.rangeHeader);
      final start = seenRange == null
          ? 0
          : int.parse(RegExp(r'bytes=(\d+)-').firstMatch(seenRange!)!.group(1)!);
      final body = payload.sublist(start);
      request.response.statusCode =
          start > 0 ? HttpStatus.partialContent : HttpStatus.ok;
      if (start > 0) {
        request.response.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-${payload.length - 1}/${payload.length}',
        );
      }
      request.response.headers.contentLength = body.length;
      request.response.add(body);
      await request.response.close();
    });

    final storage = ModelStorage(Directory('${dir.path}/models'));
    final target = storage.fileFor(id: 'lm4', filename: 'm.gguf');
    const already = 100 * 1024;
    await storage.ensureDir();
    await storage
        .partFileFor(id: 'lm4', filename: 'm.gguf')
        .writeAsBytes(payload.sublist(0, already));

    final bytes = await HttpModelDownloader().download(
      url: url('/resolve/main/m.gguf'),
      target: target,
      cancel: CancelToken(),
    );

    expect(seenRange, 'bytes=$already-');
    expect(bytes, payload.length);
    expect(await target.readAsBytes(), payload);
  });

  test('服务端不认 Range（回 200）时从头重下，不产生重复内容', () async {
    await serveFile(ignoreRange: true);
    final storage = ModelStorage(Directory('${dir.path}/models'));
    final target = storage.fileFor(id: 'lm5', filename: 'n.gguf');
    await storage.ensureDir();
    await storage.partFileFor(id: 'lm5', filename: 'n.gguf')
        .writeAsBytes(List<int>.filled(50 * 1024, 9));

    final bytes = await HttpModelDownloader().download(
      url: url('/resolve/main/n.gguf'),
      target: target,
      cancel: CancelToken(),
    );

    expect(bytes, payload.length);
    expect(await target.length(), payload.length);
    expect(await target.readAsBytes(), payload);
  });

  test('sha256 不匹配：删掉残片并报错', () async {
    await serveFile();
    final storage = ModelStorage(Directory('${dir.path}/models'));
    final target = storage.fileFor(id: 'lm5', filename: 'n.gguf');

    await expectLater(
      HttpModelDownloader().download(
        url: url('/resolve/main/n.gguf'),
        target: target,
        cancel: CancelToken(),
        expectedSha256: 'a' * 64,
      ),
      throwsA(isA<ModelHashMismatch>()),
    );
    expect(await File('${target.path}.part').exists(), isFalse);
    expect(await target.exists(), isFalse);
  });

  test('取消后保留 .part，下次能接着下', () async {
    await serveFile(chunkDelayMs: 40);
    final storage = ModelStorage(Directory('${dir.path}/models'));
    final target = storage.fileFor(id: 'lm4', filename: 'm.gguf');
    final cancel = CancelToken();

    await expectLater(
      HttpModelDownloader().download(
        url: url('/resolve/main/m.gguf'),
        target: target,
        cancel: cancel,
        onProgress: (received, total) {
          if (received > 0) cancel.cancel();
        },
      ),
      throwsA(isA<DownloadCanceled>()),
    );

    final part = File('${target.path}.part');
    expect(await part.exists(), isTrue);
    expect(await part.length(), greaterThan(0));
    expect(await part.length(), lessThan(payload.length));
    expect(await target.exists(), isFalse);
  });

  test('ModelStore 全链路：下载 → ready → 落盘 → 删除', () async {
    await serveFile();
    final storage = ModelStorage(Directory('${dir.path}/models'));
    const model = LocalModel(
      id: 't1',
      name: 'T',
      quant: 'Q4_K_M',
      sizeMb: 0,
      status: ModelStatus.notDownloaded,
      repoId: 'x/t',
      filename: 't.gguf',
    );
    final store = ModelStore(
      [model],
      downloader: HttpModelDownloader(),
      storage: storage,
      urlBuilder: (_) => url('/resolve/main/t.gguf'),
    );

    await store.download('t1');

    expect(store.byId('t1')!.status, ModelStatus.ready);
    expect(store.byId('t1')!.progress, 1);
    expect(store.downloaded.map((m) => m.id), ['t1']);
    final file = storage.fileFor(id: 't1', filename: 't.gguf');
    expect(await file.length(), payload.length);
    expect(await store.bytesOnDisk('t1'), payload.length);

    await store.remove('t1');
    expect(await file.exists(), isFalse);
    expect(store.byId('t1')!.status, ModelStatus.notDownloaded);
  });

  test('ModelStorage：字节统计与删除', () async {    final storage = ModelStorage(Directory('${dir.path}/models'));
    await storage.ensureDir();
    expect(await storage.root.exists(), isTrue);

    final target = storage.fileFor(id: 'lm4', filename: 'm.gguf');
    await target.writeAsBytes(List<int>.filled(1000, 1));
    await storage
        .partFileFor(id: 'lm4', filename: 'm.gguf')
        .writeAsBytes(List<int>.filled(250, 1));

    expect(
      await storage.bytesOnDisk(id: 'lm4', filename: 'm.gguf'),
      1250,
    );

    await storage.delete(id: 'lm4', filename: 'm.gguf');
    expect(await target.exists(), isFalse);
    expect(
      await storage.partFileFor(id: 'lm4', filename: 'm.gguf').exists(),
      isFalse,
    );
  });
}
