// ignore_for_file: prefer_initializing_formals

import 'package:flutter/material.dart';

import '../models/domain.dart';

/// 短信拦截状态：AI 判定 / 关键词开关、规则增删、记录清理。
class SmsStore extends ChangeNotifier {
  SmsStore({required List<BlockRule> rules, required List<SmsRecord> records})
      : _rules = rules,
        _records = records;

  final List<BlockRule> _rules;
  final List<SmsRecord> _records;

  bool aiEnabled = true;
  bool keywordEnabled = true;

  List<BlockRule> get rules => List.unmodifiable(_rules);
  List<SmsRecord> get records => List.unmodifiable(_records);

  int get blockedCount => _records.where((r) => r.action == '已过滤').length;
  int get aiRuledCount => _records.where((r) => r.aiRuled).length;

  void setAi(bool v) {
    aiEnabled = v;
    notifyListeners();
  }

  void setKeyword(bool v) {
    keywordEnabled = v;
    notifyListeners();
  }

  void addRule(String pattern, BlockRuleKind kind) {
    _rules.insert(
      0,
      BlockRule(
        id: 'b${DateTime.now().microsecondsSinceEpoch}',
        pattern: pattern,
        kind: kind,
        hits: 0,
      ),
    );
    notifyListeners();
  }

  void removeRule(String id) {
    _rules.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  void clearRecords() {
    _records.clear();
    notifyListeners();
  }
}
