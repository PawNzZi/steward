import 'package:flutter/material.dart';

import '../models/domain.dart';

/// 模型库状态：下载 / 暂停 / 删除 / 切换当前模型。
///
/// 只做状态流转，具体下载由后续接入的下载器（HuggingFace CDN + 断点续传）实现。
class ModelStore extends ChangeNotifier {
  ModelStore(List<LocalModel> initial)
      : _models = initial,
        _activeId = initial.firstWhere((m) => m.status == ModelStatus.ready).id;

  final List<LocalModel> _models;
  String _activeId;

  List<LocalModel> get models => List.unmodifiable(_models);
  String get activeId => _activeId;
  LocalModel get active =>
      _models.firstWhere((m) => m.id == _activeId, orElse: () => _models.first);

  /// 已经下载完成、可以直接加载的模型。
  List<LocalModel> get downloaded =>
      _models.where((m) => m.status == ModelStatus.ready).toList();

  /// 还没准备好的模型：未下载 / 下载中 / 暂停 / 出错，模型库列表用这个。
  ///
  /// 下载中和暂停的模型必须留在原列表里，否则点一下「下载」卡片就跳到上面
  /// 的「已下载」，暂停后更是两边都不属于、直接从界面上消失。
  List<LocalModel> get pending =>
      _models.where((m) => m.status != ModelStatus.ready).toList();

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

  /// 开始（或继续）下载并模拟进度推进。
  ///
  /// 已经在下载中的模型再次触发会被忽略，避免点两下跑出两个进度循环。
  Future<void> download(String id) async {
    final current = byId(id);
    if (current == null || current.status == ModelStatus.downloading) return;
    _update(id, (m) => m.copyWith(status: ModelStatus.downloading));
    while (true) {
      await Future<void>.delayed(const Duration(milliseconds: 220));
      final m = byId(id);
      if (m == null || m.status != ModelStatus.downloading) return;
      final next = (m.progress + 0.045).clamp(0.0, 1.0);
      if (next >= 1.0) {
        _update(id, (x) => x.copyWith(
              status: ModelStatus.ready,
              progress: 1,
            ));
        return;
      }
      _update(id, (x) => x.copyWith(progress: next));
    }
  }

  void pause(String id) => _update(id, (m) => m.copyWith(status: ModelStatus.paused));

  void remove(String id) {
    _update(id, (m) => m.copyWith(status: ModelStatus.notDownloaded, progress: 0));
    // 删除的若是当前使用模型，回退到第一个可用模型。
    if (_activeId == id) {
      final fallback = _models
          .where((m) => m.status == ModelStatus.ready)
          .map((m) => m.id)
          .toList();
      if (fallback.isNotEmpty) _activeId = fallback.first;
    }
    notifyListeners();
  }

  /// 只切换状态，不改磁盘；由真实下载器回调触发。
  void setProgress(String id, double progress) =>
      _update(id, (m) => m.copyWith(progress: progress));
}
