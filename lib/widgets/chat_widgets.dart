import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models/domain.dart';
import '../theme/app_theme.dart';
import 'common.dart';
import 'format_utils.dart';

/// 工具调用卡片：显示 MCP server、耗时、结果摘要。
class ToolCallCard extends StatelessWidget {
  const ToolCallCard({super.key, required this.call});

  final ToolCall call;

  Color get _color => switch (call.status) {
        ToolCallStatus.success => AppColors.success,
        ToolCallStatus.running => AppColors.info,
        ToolCallStatus.pending => AppColors.warning,
        ToolCallStatus.failed => AppColors.danger,
      };

  IconData get _icon => switch (call.status) {
        ToolCallStatus.success => CupertinoIcons.checkmark_circle,
        ToolCallStatus.running => CupertinoIcons.arrow_2_circlepath,
        ToolCallStatus.pending => CupertinoIcons.clock,
        ToolCallStatus.failed => CupertinoIcons.exclamationmark_circle,
      };

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      decoration: BoxDecoration(
        color: dark ? AppColors.surfaceDarkAlt : AppColors.surfaceLightAlt,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                Icon(_icon, size: 14, color: _color),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    call.name,
                    style: AppText.mono(context).copyWith(fontSize: 11.5),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (call.durationMs != null)
                  Text('${call.durationMs} ms',
                      style: AppText.caption(context).copyWith(fontSize: 11)),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: dark ? const Color(0xFF3A3A3C) : const Color(0xFFDDDDE3),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(call.summary,
                          style: AppText.caption(context)
                              .copyWith(fontSize: 11.5)),
                    ),
                    if (call.server != null)
                      Pill(label: call.server!, dense: true),
                  ],
                ),
                if (call.output != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    call.output!,
                    style: AppText.caption(context).copyWith(
                      fontSize: 11.5,
                      color: AppText.bodyMuted(context).color,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 助手执行步骤列表（拆解 → 调用 → 结果）。
class StepsList extends StatelessWidget {
  const StepsList({super.key, required this.steps});

  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.accentDeep.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(
          color: AppColors.accentDeep.withValues(alpha: 0.30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.list_bullet_indent,
                  size: 13, color: AppText.accentOf(context)),
              const SizedBox(width: 6),
              Text('执行步骤',
                  style: AppText.label(context).copyWith(
                      color: AppText.accentOf(context), fontSize: 11.5)),
            ],
          ),
          const SizedBox(height: 6),
          ...steps.asMap().entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 16,
                        child: Text('${e.key + 1}',
                            style: AppText.caption(context)
                                .copyWith(color: AppText.accentOf(context))),
                      ),
                      Expanded(
                        child: Text(
                          e.value,
                          style: AppText.caption(context)
                              .copyWith(height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// 单条消息。
class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatRole.user;
    if (isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 300),
          margin: const EdgeInsets.only(bottom: AppSpacing.lg, left: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.accentDeep,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(AppRadii.lg),
              topRight: Radius.circular(AppRadii.lg),
              bottomLeft: Radius.circular(AppRadii.lg),
              bottomRight: Radius.circular(AppRadii.xs),
            ),
          ),
          child: Text(
            message.text,
            style: AppText.body(context).copyWith(color: Colors.white),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl, right: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: AppColors.accentDeep.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppRadii.xs),
                ),
                child: Icon(Icons.blur_on,
                    size: 13, color: AppText.accentOf(context)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text('管家', style: AppText.label(context).copyWith(fontSize: 12)),
              const SizedBox(width: AppSpacing.sm),
              Text(formatClock(message.timestamp),
                  style: AppText.caption(context).copyWith(fontSize: 11)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(message.text, style: AppText.body(context)),
          if (message.steps.isNotEmpty) StepsList(steps: message.steps),
          ...message.toolCalls.map((c) => ToolCallCard(call: c)),
        ],
      ),
    );
  }
}
