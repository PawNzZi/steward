import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../data/mock_data.dart';
import '../../models/domain.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// 二级页：拦截记录。
class SmsRecordsPage extends StatelessWidget {
  const SmsRecordsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      builder: (context) {
        final store = context.sms;
        final records = store.records;
        return GlassShell(
          title: '拦截记录',
          actions: [
              if (records.isNotEmpty)
                GlassIconButton(
                  icon: const Icon(CupertinoIcons.delete),
                  onPressed: () => _confirmClear(context, store.clearRecords),
                ),
            ],
          body: ListView(
              padding: pageInsets(context),
              children: [
                ContentCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(CupertinoIcons.eye_slash,
                              size: 15, color: AppColors.warning),
                          const SizedBox(width: 6),
                          Text('这些记录从哪来',
                              style: AppText.label(context).copyWith(
                                  color: AppColors.warning, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '系统不会把已过滤短信长期开放给第三方，短信正文只在系统「信息」App 里可见。'
                        '这里的记录是过滤扩展在判定时写入本地统计库的结果，只保留发件人、'
                        '分类和脱敏摘要，原文不落盘。',
                        style: AppText.caption(context).copyWith(height: 1.6),
                      ),
                    ],
                  ),
                ),
                if (records.isEmpty)
                  const EmptyHint(
                    text: '暂无记录\n拦截发生后会在这里出现',
                    icon: CupertinoIcons.shield,
                  )
                else ...[
                  const SizedBox(height: AppSpacing.xl),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      StatusPill('已过滤 ${store.blockedCount}',
                          color: AppColors.danger),
                      StatusPill('AI 判定 ${store.aiRuledCount}',
                          color: AppColors.accent),
                      Pill(label: '共 ${records.length} 条', dense: true),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ...records.map((r) => _RecordCard(record: r)),
                ],
              ],
            ),
        );
      },
    );
  }

  void _confirmClear(BuildContext context, VoidCallback onConfirm) {
    showGlassConfirmationDialog<void>(
      context: context,
      title: '清空记录',
      message: '本地统计记录将被删除，已过滤的短信不受影响。',
      actions: [
        GlassConfirmationDialogAction(
          label: '清空',
          isDestructive: true,
          onPressed: onConfirm,
        ),
      ],
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.record});

  final SmsRecord record;

  @override
  Widget build(BuildContext context) {
    final blocked = record.action == '已过滤';
    final color = blocked ? AppColors.danger : AppColors.success;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ContentCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // 发件人可能很长（106 号段 / 境外号码），必须让它先收缩，
                // 否则整行会把分类标签和时间戳挤出屏幕。
                Flexible(
                  child: Text(
                    record.sender,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label(context).copyWith(fontSize: 13),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                StatusPill(record.action, color: color),
                if (record.category != null) ...[
                  const SizedBox(width: 6),
                  Pill(label: record.category!, dense: true),
                ],
                const Spacer(),
                Text(formatTime(record.receivedAt),
                    style: AppText.caption(context)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              record.body,
              style: AppText.caption(context)
                  .copyWith(color: AppText.bodyMuted(context).color, height: 1.55),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (record.aiRuled && record.confidence != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.psychology_alt_outlined,
                      size: 12, color: AppText.accentOf(context)),
                  const SizedBox(width: 4),
                  Text(
                    'AI 判定 · 置信度 ${(record.confidence! * 100).toStringAsFixed(0)}%',
                    style: AppText.caption(context)
                        .copyWith(color: AppText.accentOf(context)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
