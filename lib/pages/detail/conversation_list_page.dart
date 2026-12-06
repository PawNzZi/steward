import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../data/mock_data.dart';
import '../../models/domain.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// 二级页：会话列表（新建 / 切换 / 重命名 / 删除）。
class ConversationListPage extends StatelessWidget {
  const ConversationListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      builder: (context) {
        final store = context.conversations;
        final items = store.items;

        return GlassScaffold(
          appBar: GlassAppBar(
            title: const Text('对话记录'),
            actions: [
              GlassIconButton(
                icon: const Icon(CupertinoIcons.square_pencil),
                onPressed: () {
                  store.create();
                  Navigator.pop(context);
                },
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 32),
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                      left: 4, bottom: AppSpacing.md),
                  child: Text('保存在本机，不会同步到任何服务器。',
                      style: AppText.caption(context)),
                ),
                if (items.isEmpty)
                  EmptyHint(
                    text: '还没有对话\n点右上角新建一段',
                    icon: Icons.chat_bubble_outline,
                  )
                else
                  ...items.map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _ConversationTile(
                        conversation: c,
                        selected: c.id == store.currentId,
                        onTap: () {
                          store.select(c.id);
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.selected,
    required this.onTap,
  });

  final Conversation conversation;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final store = context.conversations;

    return ContentCard(
      onTap: onTap,
      color: selected
          ? AppColors.accentDeep.withValues(alpha: dark ? 0.28 : 0.10)
          : null,
      child: Row(
        children: [
          if (conversation.pinned)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Icon(CupertinoIcons.pin,
                  size: 13, color: AppText.accentOf(context)),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  conversation.title.isEmpty ? '新对话' : conversation.title,
                  style: AppText.subtitle(context).copyWith(
                    fontSize: 15,
                    color: conversation.title.isEmpty
                        ? AppText.bodyMuted(context).color
                        : null,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  conversation.preview,
                  style: AppText.caption(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatRelative(conversation.updatedAt)} · ${conversation.messageCount} 条消息',
                  style: AppText.caption(context),
                ),
              ],
            ),
          ),
          GlassIconButton(
            icon: const Icon(CupertinoIcons.ellipsis),
            size: 36,
            onPressed: () => _showActions(context, conversation, store),
          ),
        ],
      ),
    );
  }

  void _showActions(
      BuildContext context, Conversation c, dynamic store) {
    showGlassConfirmationDialog<void>(
      context: context,
      title: c.title.isEmpty ? '新对话' : c.title,
      actions: [
        GlassConfirmationDialogAction(
          label: '重命名',
          onPressed: () => _rename(context, c),
        ),
        GlassConfirmationDialogAction(
          label: '删除',
          isDestructive: true,
          onPressed: () => store.delete(c.id),
        ),
      ],
      showCancelButton: true,
    );
  }

  void _rename(BuildContext context, Conversation c) {
    final controller = TextEditingController(text: c.title);
    GlassDialog.show(
      context: context,
      title: '重命名对话',
      message: '给这段对话起个容易找的名字。',
      actions: [
        GlassDialogAction(
          label: '取消',
          onPressed: () => Navigator.of(context).pop(),
        ),
        GlassDialogAction(
          label: '保存',
          isPrimary: true,
          onPressed: () {
            context.conversations.rename(c.id, controller.text.trim());
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}
