import 'package:flutter/material.dart';

import '../models/domain.dart';

/// 技能状态：启用开关、权限申请。
class SkillStore extends ChangeNotifier {
  SkillStore(List<SkillItem> initial) : _skills = initial;

  final List<SkillItem> _skills;

  List<SkillItem> get skills => List.unmodifiable(_skills);

  int get enabledCount => _skills.where((s) => s.enabled).length;

  SkillItem? byId(String id) {
    for (final s in _skills) {
      if (s.id == id) return s;
    }
    return null;
  }

  void _update(String id, SkillItem Function(SkillItem) fn) {
    final i = _skills.indexWhere((s) => s.id == id);
    if (i < 0) return;
    _skills[i] = fn(_skills[i]);
    notifyListeners();
  }

  void toggle(String id, bool enabled) =>
      _update(id, (s) => s.copyWith(enabled: enabled));

  /// 申请权限：真实实现会调用 HealthKit / EventKit 的授权 API，
  /// 这里模拟一个用户确认后的结果。
  Future<PermissionState> requestPermission(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    _update(
      id,
      (s) => s.copyWith(
        permissionState: PermissionState.granted,
        permissionDetail: '已授权 · 今天 13:42',
      ),
    );
    return PermissionState.granted;
  }

  void revoke(String id) => _update(
        id,
        (s) => s.copyWith(permissionState: PermissionState.notRequested, permissionDetail: null),
      );
}
