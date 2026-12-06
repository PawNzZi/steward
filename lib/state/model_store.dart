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
      final bytes = await _downloader.download(
        url: _urlBuilder(model),
        target: _storage.fileFor(id: model.id, filename: model.filename),
        cancel: cancel,
        expectedSha256: model.sha256,
        onProgress: (received, total) {
          if (cancel.isCanceled || total <= 0) return;
          final next = (received / total).clamp(0.0, 1.0);
          // 进度每变化 1% 才通知一次界面。
          if (next - job.lastReported >= 0.01 || next >= 1.0) {
            job.lastReported = next;
            _update(id, (m) => m.copyWith(progress: next));
          }
        },
      );
      final sizeMb = bytes ~/ (1024 * 1024);
      _update(id, (m) => m.copyWith(
            status: ModelStatus.ready,
            progress: 1,
            sizeMb: sizeMb > 0 ? sizeMb : m.sizeMb,
            errorMessage: '',
          ));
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

  /// 暂停：停掉网络，保留 `.part` 供下次续传。
  void pause(String id) {
    final job = _jobs.remove(id);
    job?.cancel.cancel();
    _update(id, (m) => m.copyWith(status: ModelStatus.paused));
  }

  /// 取消下载并删掉残片，回到「未下载」。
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
      final fallback = _models
          .where((m) => m.status == ModelStatus.ready)
          .map((m) => m.id)
          .toList();
      if (fallback.isNotEmpty) {
        _activeId = fallback.first;
        notifyListeners();
      }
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
