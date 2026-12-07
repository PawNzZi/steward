import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/domain.dart';
import '../services/model_downloader.dart';
import '../services/model_storage.dart';

/// 由模型元数据构造下载地址。
typedef ModelUrlBuilder = String Function(LocalModel model);

/// 模型库状态：真实下载 / 暂停 / 取消 / 删除 / 切换当前模型。
///
/// 下载由 [ModelDownloader] 完成（默认 [HttpModelDownloader]），文件放在
/// [ModelStorage] 指向的沙盒目录。这里只负责状态流转和进度节流：
/// 进度回调每个网络分片都会触发，直接 notify 会每秒重建几十次界面。
class ModelStore extends ChangeNotifier {
  ModelStore(
    List<LocalModel> initial, {
    ModelDownloader? downloader,
    ModelFileStore? storage,
    ModelUrlBuilder? urlBuilder,
  })  : _models = initial,
        _downloader = downloader ?? HttpModelDownloader(),
        _storage = storage ?? ModelStorage.defaultRoot(),
        _urlBuilder = urlBuilder ?? ((m) => m.downloadUrl),
        _activeId = initial.firstWhere(
          (m) => m.status == ModelStatus.ready,
          orElse: () => initial.first,
        ).id;

  final List<LocalModel> _models;
  final ModelDownloader _downloader;
  final ModelFileStore _storage;

  /// 下载地址的构造方式。默认走 HuggingFace 直链；测试、镜像站可以替换。
  final ModelUrlBuilder _urlBuilder;

  /// 正在跑的下载任务；同一模型同时只允许一个。
  final Map<String, _Job> _jobs = {};

  String _activeId;

  List<LocalModel> get models => List.unmodifiable(_models);
  String get activeId => _activeId;
  LocalModel get active =>
      _models.firstWhere((m) => m.id == _activeId, orElse: () => _models.first);

  ModelFileStore get storage => _storage;

  /// 已经下载完成、可以直接加载的模型。
  List<LocalModel> get downloaded =>
      _models.where((m) => m.status == ModelStatus.ready).toList();

  /// 还没准备好的模型：未下载 / 下载中 / 暂停 / 出错，模型库列表用这个。
  ///
  /// 下载中和暂停的模型必须留在原列表里，否则点一下「下载」卡片就跳到上面
  /// 的「已下载」，暂停后更是两边都不属于、直接从界面上消失。
  List<LocalModel> get pending =>
      _models.where((m) => m.status != ModelStatus.ready).toList();

  bool isDownloading(String id) => _jobs.containsKey(id);

  LocalModel? byId(String id) {
    for (final m in _models) {
      if (m.id == id) return m;
    }
    return null;
  }

  void _update(String id, LocalModel Function(LocalModel) fn) {
    final i = _models.indexWhere((m) => m.id == id);
    if (i < 0) return;
    _models[i] = fn(_models[i]);
    notifyListeners();
  }

  void select(String id) {
    final m = byId(id);
    if (m == null || m.status != ModelStatus.ready) return;
    _activeId = id;
    notifyListeners();
  }

  /// 开始（或继续）下载。
  ///
  /// 已经在下载中的模型再次触发会被忽略，避免点两下跑出两个任务。
  Future<void> download(String id) async {
    final model = byId(id);
    if (model == null || _jobs.containsKey(id)) return;
    if (model.status == ModelStatus.ready) return;

    final cancel = CancelToken();
    final job = _Job(cancel);
    _jobs[id] = job;
    _update(id, (m) => m.copyWith(
          status: ModelStatus.downloading,
          errorMessage: '',
        ));

    try {
      await _storage.ensureDir();
      final bytes = await _downloadWithMirrorFallback(model, cancel, (received,
          total) {
        if (cancel.isCanceled || total <= 0) return;
        final next = (received / total).clamp(0.0, 1.0);
        // 进度每变化 1% 才通知一次界面。
        if (next - job.lastReported >= 0.01 || next >= 1.0) {
          job.lastReported = next;
          _update(id, (m) => m.copyWith(progress: next));
        }
      });
      final sizeMb = bytes ~/ (1024 * 1024);
      _update(id, (m) => m.copyWith(
            status: ModelStatus.ready,
            progress: 1,
            sizeMb: sizeMb > 0 ? sizeMb : m.sizeMb,
            errorMessage: '',
          ));
      // 刚下完的模型如果比「当前使用」更实在，就切过去：
      // 种子数据里的 ready 模型在真机上并没有文件，不切会导致刚下完却用不了。
      await _promoteIfActiveMissing(id);
    } on DownloadCanceled {
      // 状态已由 pause / remove 设置，这里什么都不做。
    } on ModelHashMismatch catch (e) {
      _update(id, (m) => m.copyWith(
            status: ModelStatus.error,
            progress: 0,
            errorMessage: '$e，请重试',
          ));
    } catch (e) {
      _update(id, (m) => m.copyWith(
            status: ModelStatus.error,
            errorMessage: _friendlyError(e),
          ));
    } finally {
      _jobs.remove(id);
      notifyListeners();
    }
  }

  /// 先直连 HuggingFace，网络层失败时回退一次 hf-mirror（国内可用的镜像）。
  ///
  /// 只有「连不上 / 超时 / 握手失败 / 5xx」才回退；404、401 这类是文件本身
  /// 的问题，换镜像也没用，直接报错。`.part` 是共用的，回退后照样续传。
  Future<int> _downloadWithMirrorFallback(
    LocalModel model,
    CancelToken cancel,
    void Function(int received, int total) onProgress,
  ) async {
    final primary = _urlBuilder(model);
    final target = _storage.fileFor(id: model.id, filename: model.filename);
    try {
      return await _downloader.download(
        url: primary,
        target: target,
        cancel: cancel,
        expectedSha256: model.sha256,
        onProgress: onProgress,
      );
    } catch (e) {
      final mirror = _mirrorUrl(primary);
      if (cancel.isCanceled || mirror == primary || !_isNetworkError(e)) {
        rethrow;
      }
      debugPrint('直连失败（$e），改走镜像：$mirror');
      return _downloader.download(
        url: mirror,
        target: target,
        cancel: cancel,
        expectedSha256: model.sha256,
        onProgress: onProgress,
      );
    }
  }

  static String _mirrorUrl(String url) => url
      .replaceFirst('https://huggingface.co', 'https://hf-mirror.com')
      .replaceFirst('http://huggingface.co', 'https://hf-mirror.com');

  static bool _isNetworkError(Object error) {
    if (error is SocketException || error is TimeoutException) return true;
    if (error is HttpException) {
      final message = error.message;
      return !(message.contains('404') ||
          message.contains('401') ||
          message.contains('403'));
    }
    return false;
  }

  /// 暂停：停掉网络，保留 `.part` 供下次续传。
  void pause(String id) {
    final job = _jobs.remove(id);
    job?.cancel.cancel();
    _update(id, (m) => m.copyWith(status: ModelStatus.paused));
  }

  /// 删除下载的文件与残片，回到「未下载」。
  Future<void> remove(String id) async {
    final model = byId(id);
    if (model == null) return;
    _jobs.remove(id)?.cancel.cancel();
    try {
      await _storage.delete(id: model.id, filename: model.filename);
    } on FileSystemException {
      // 文件不在了也不影响状态。
    }
    _update(id, (m) => m.copyWith(
          status: ModelStatus.notDownloaded,
          progress: 0,
          errorMessage: '',
        ));
    if (_activeId == id) {
      await _pickActiveFromDisk();
    }
  }

  /// 当前模型只是「标着 ready」、磁盘上并没有文件时，把刚下完的换上去。
  Future<void> _promoteIfActiveMissing(String downloadedId) async {
    try {
      final current = active;
      final bytes =
          await _storage.bytesOnDisk(id: current.id, filename: current.filename);
      if (bytes <= 0 && current.id != downloadedId) {
        _activeId = downloadedId;
        notifyListeners();
      }
    } on FileSystemException {
      // 读不到磁盘就保持现状。
    }
  }

  /// 当前模型被删掉后，优先切到「磁盘上真的有文件」的模型。
  Future<void> _pickActiveFromDisk() async {
    final ready = _models.where((m) => m.status == ModelStatus.ready).toList();
    String? withFile;
    for (final m in ready) {
      try {
        if (await _storage.bytesOnDisk(id: m.id, filename: m.filename) > 0) {
          withFile = m.id;
          break;
        }
      } on FileSystemException {
        continue;
      }
    }
    final next = withFile ?? (ready.isNotEmpty ? ready.first.id : null);
    if (next != null && next != _activeId) {
      _activeId = next;
      notifyListeners();
    }
  }

  /// 本地已落盘的字节数（用于删除前提示、存储统计）。
  Future<int> bytesOnDisk(String id) async {
    final m = byId(id);
    if (m == null) return 0;
    return _storage.bytesOnDisk(id: m.id, filename: m.filename);
  }

  @override
  void dispose() {
    for (final job in _jobs.values) {
      job.cancel.cancel();
    }
    _jobs.clear();
    super.dispose();
  }
}

class _Job {
  _Job(this.cancel);

  final CancelToken cancel;
  double lastReported = 0;
}

String _friendlyError(Object error) {
  if (error is HttpException) {
    final code = error.message;
    return '下载失败：$code';
  }
  if (error is SocketException) {
    return '网络不可用：${error.osError?.message ?? error.message}';
  }
  final text = error.toString();
  if (text.contains('HTTP 404')) return '下载失败：文件不存在（404）';
  if (text.contains('HTTP 401') || text.contains('HTTP 403')) {
    return '下载失败：仓库需要登录或已下架';
  }
  return '下载失败：$text';
}
