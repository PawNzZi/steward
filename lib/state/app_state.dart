import 'package:flutter/material.dart';

import '../services/llm_engine.dart';
import 'conversation_store.dart';
import 'model_store.dart';
import 'skill_store.dart';
import 'sms_store.dart';

export 'conversation_store.dart';
export 'model_store.dart';
export 'skill_store.dart';
export 'sms_store.dart';

/// 极简应用状态：InheritedWidget 下发具体类型，页面按需取用。
class AppState extends StatelessWidget {
  const AppState({
    super.key,
    required this.conversations,
    required this.models,
    required this.skills,
    required this.sms,
    required this.llm,
    required this.child,
  });

  final ConversationStore conversations;
  final ModelStore models;
  final SkillStore skills;
  final SmsStore sms;

  /// 本地推理引擎（默认真 llama.cpp，测试里注入假实现）。
  final LlmEngine llm;

  final Widget child;

  static AppState of(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<_AppStateScope>();
    assert(s != null, 'AppState not found');
    return s!.state;
  }

  @override
  Widget build(BuildContext context) {
    return _AppStateScope(state: this, child: child);
  }
}

class _AppStateScope extends InheritedWidget {
  const _AppStateScope({required this.state, required super.child});

  final AppState state;

  @override
  bool updateShouldNotify(_AppStateScope oldWidget) => state != oldWidget.state;
}

extension AppStateX on BuildContext {
  ConversationStore get conversations => AppState.of(this).conversations;
  ModelStore get models => AppState.of(this).models;
  SkillStore get skills => AppState.of(this).skills;
  SmsStore get sms => AppState.of(this).sms;
  LlmEngine get llm => AppState.of(this).llm;
}

/// 页面骨架：任一 store 变化即重建。
class StoreScope extends StatelessWidget {
  const StoreScope({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final s = AppState.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge([s.conversations, s.models, s.skills, s.sms]),
      builder: (ctx, _) => builder(ctx),
    );
  }
}
