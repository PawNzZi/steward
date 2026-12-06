import 'package:flutter/material.dart';

import '../models/domain.dart';

/// 会话列表的状态与操作（新建 / 重命名 / 删除 / 切换当前会话）。
class ConversationStore extends ChangeNotifier {
  ConversationStore(List<Conversation> initial)
      : _items = initial, _currentId = initial.first.id;

  final List<Conversation> _items;
  String _currentId;

  List<Conversation> get items => List.unmodifiable(_items);
  String get currentId => _currentId;

  Conversation get current =>
      _items.firstWhere((c) => c.id == _currentId, orElse: () => _items.first);

  void select(String id) {
    if (_currentId == id) return;
    _currentId = id;
    notifyListeners();
  }

  /// 在列表最前面插入空白会话，并切换到它（进入欢迎页）。
  Conversation create({String? title}) {
    final c = Conversation(
      id: 'c${DateTime.now().microsecondsSinceEpoch}',
      title: title ?? '',
      updatedAt: DateTime.now(),
      messages: const [],
    );
    _items.insert(0, c);
    _currentId = c.id;
    notifyListeners();
    return c;
  }

  void delete(String id) {
    final index = _items.indexWhere((c) => c.id == id);
    if (index < 0) return;
    _items.removeAt(index);
    if (_currentId == id) {
      _currentId = _items.isNotEmpty ? _items.first.id : '';
    }
    if (_items.isEmpty) {
      create(title: '');
    }
    notifyListeners();
  }

  void rename(String id, String title) {
    final i = _items.indexWhere((c) => c.id == id);
    if (i < 0) return;
    final old = _items[i];
    _items[i] = Conversation(
      id: old.id,
      title: title,
      updatedAt: old.updatedAt,
      messages: old.messages,
      pinned: old.pinned,
    );
    notifyListeners();
  }

  /// 追加消息；若是会话的第一条用户消息，自动用其内容生成标题。
  void appendMessage(String conversationId, ChatMessage message) {
    final i = _items.indexWhere((c) => c.id == conversationId);
    if (i < 0) return;
    final old = _items[i];
    final messages = [...old.messages, message];
    var title = old.title;
    if (title.trim().isEmpty && message.role == ChatRole.user) {
      title = message.text.length > 18
          ? '${message.text.substring(0, 18)}…'
          : message.text;
    }
    _items[i] = Conversation(
      id: old.id,
      title: title,
      updatedAt: DateTime.now(),
      messages: messages,
      pinned: old.pinned,
    );
    notifyListeners();
  }
}
