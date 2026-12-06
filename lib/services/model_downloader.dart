import 'dart:io';

import 'package:crypto/crypto.dart';

/// 用户取消下载（暂停、取消、离开页面）时抛出。
class DownloadCanceled implements Exception {
  const DownloadCanceled();

  @override
  String toString() => '下载已取消';
}

/// 校验失败：文件内容和 HuggingFace 上记录的不一致。
class ModelHashMismatch implements Exception {
  const ModelHashMismatch(this.expected, this.actual);

  final String expected;
  final String actual;

  @override
  String toString() => '文件校验失败（sha256 不一致）';
}

/// 取消令牌。暂停 / 取消 / dispose 都通过它叫停正在跑的下载。
class CancelToken {
  bool _canceled = false;

  bool get isCanceled => _canceled;

  void cancel() => _canceled = true;
}

/// 进度回调：已收字节数、总字节数（未知时为 0）。
typedef DownloadProgress = void Function(int received, int total);

/// 模型下载器。
///
/// 抽成接口是为了测试能注入本地 HTTP 服务或假实现，不去碰 HuggingFace。
/// 返回写盘成功的字节数，调用方不需要再读文件。
abstract class ModelDownloader {
  Future<int> download({
    required String url,
    required File target,
    required CancelToken cancel,
    DownloadProgress? onProgress,
    String? expectedSha256,
  });
}

/// 真实下载：HTTP(S) → 沙盒文件。
///
/// 行为：
/// - 先写 `<target>.part`，成功后原子改名，下载一半被杀掉也不会留半截正式文件；
/// - 已经存在 `.part` 时发 `Range: bytes=<n>-` 续传；服务端不认（回 200）就从头重来；
/// - 支持取消，取消后保留 `.part`，下次接着下；
/// - 给了 sha256 就校验整个文件，不匹配直接删掉并报错。
class HttpModelDownloader implements ModelDownloader {
  HttpModelDownloader({
    this.connectionTimeout = const Duration(seconds: 30),
  });

  final Duration connectionTimeout;

  @override
  Future<int> download({
    required String url,
    required File target,
    required CancelToken cancel,
    DownloadProgress? onProgress,
    String? expectedSha256,
  }) async {
    await target.parent.create(recursive: true);
    final part = File('${target.path}.part');
    var received = await part.exists() ? await part.length() : 0;

    final client = HttpClient()..connectionTimeout = connectionTimeout;
    try {
      final request = await client.getUrl(Uri.parse(url));
      // 不要压缩：gzip 会让 Content-Length 与真实字节数对不上，Range 也没法续。
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      if (received > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$received-');
      }

      final response = await request.close();
      final int total;
      switch (response.statusCode) {
        case HttpStatus.ok:
          // 服务端不认 Range：从头开始。
          received = 0;
          total = response.contentLength > 0
              ? response.contentLength
              : 0;
        case HttpStatus.partialContent:
          total = _parseContentRangeTotal(response) ??
              (response.contentLength > 0
                  ? received + response.contentLength
                  : 0);
        case HttpStatus.requestedRangeNotSatisfiable:
          // 已经下完了（`.part` 长度等于文件长度）。
          total = received;
        default:
          throw HttpException(
            'HTTP ${response.statusCode}：下载失败',
            uri: Uri.parse(url),
          );
      }

      final sink = part.openWrite(
        mode: received > 0 && response.statusCode == HttpStatus.partialContent
            ? FileMode.append
            : FileMode.write,
      );
      try {
        onProgress?.call(received, total);
        await for (final chunk in response) {
          if (cancel.isCanceled) throw const DownloadCanceled();
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(received, total);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
    } finally {
      client.close(force: true);
    }

    if (cancel.isCanceled) throw const DownloadCanceled();

    if (expectedSha256 != null && expectedSha256.isNotEmpty) {
      final actual = (await sha256.bind(part.openRead()).first).toString();
      if (actual.toLowerCase() != expectedSha256.toLowerCase()) {
        await part.delete();
        throw ModelHashMismatch(expectedSha256, actual);
      }
    }

    if (await target.exists()) await target.delete();
    await part.rename(target.path);
    final size = await target.length();
    onProgress?.call(size, size);
    return size;
  }

  /// `Content-Range: bytes 100-999/1000` → 1000。
  int? _parseContentRangeTotal(HttpClientResponse response) {
    final range = response.headers.value(HttpHeaders.contentRangeHeader);
    if (range == null) return null;
    final slash = range.lastIndexOf('/');
    if (slash < 0) return null;
    return int.tryParse(range.substring(slash + 1).trim());
  }
}
