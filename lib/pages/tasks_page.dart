import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../data/mock_data.dart';
import '../models/domain.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'detail/health_report_page.dart';

class TasksPage extends StatelessWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tasks = MockData.tasks();
    final running = tasks.where((t) => t.status == TaskStatus.running).toList();
    final upcoming = tasks
        .where((t) =>
            t.status == TaskStatus.scheduled || t.status == TaskStatus.failed)
        .toList();
    final done = tasks.where((t) => t.status == TaskStatus.done).toList();

    return GlassScaffold(
      appBar: GlassAppBar(
        title: const Text('任务与提醒'),
        actions: [
          GlassIconButton(
            icon: const Icon(CupertinoIcons.add),
            onPressed: () => GlassToast.show(
              context,
              message: '新建提醒：后续接入提醒事项框架',
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xxl),
          children: [
            const _SummaryRow(),
            const SizedBox(height: AppSpacing.xl),
            _HealthEntry(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const HealthReportPage()),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (running.isNotEmpty) ...[
              const SectionTitle(title: '执行中'),
              ...running.map((t) => _RunningCard(task: t)),
              const SizedBox(height: AppSpacing.xl),
            ],
            const SectionTitle(title: '即将提醒'),
            _Timeline(items: upcoming),
            const SizedBox(height: AppSpacing.xl),
            if (done.isNotEmpty) ...[
              const SectionTitle(title: '已完成'),
              ...done.map((t) => _DoneRow(task: t)),
            ],
          ],
        ),
      ),
    );
  }
}

class _HealthEntry extends StatelessWidget {
  const _HealthEntry({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      builder: (context) {
        final skill = context.skills.byId('s4');
        final granted = skill?.permissionState == PermissionState.granted;
        final health = MockData.health();

        return ContentCard(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(CupertinoIcons.heart,
                      size: 18, color: AppColors.danger),
                  const SizedBox(width: AppSpacing.sm),
                  Text('健康周报',
                      style: AppText.subtitle(context).copyWith(fontSize: 15)),
                  const Spacer(),
                  if (!granted)
                    const StatusPill('待授权', color: AppColors.warning)
                  else
                    const StatusPill('已授权', color: AppColors.success),
                  const SizedBox(width: 4),
                  Icon(CupertinoIcons.chevron_right,
                      size: 16, color: AppText.caption(context).color),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (!granted)
                Text(
                  '在「技能」里给健康周报授权后，这里会显示步数、睡眠与心率的汇总。',
                  style: AppText.caption(context).copyWith(height: 1.5),
                )
              else
                Row(
                  children: [
                    _chip(context, '${health.steps} 步'),
                    _chip(context, '睡眠 ${health.sleepHours}h'),
                    _chip(context, '心率 ${health.restingHeartRate}'),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _chip(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        child: Pill(label: text, dense: true),
      );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
          child: _StatCard(
            value: '3',
            label: '今日任务',
            icon: CupertinoIcons.today,
            color: AppColors.accent,
          ),
        ),
        SizedBox(width: AppSpacing.md),
        Expanded(
          child: _StatCard(
            value: '1',
            label: '执行中',
            icon: CupertinoIcons.play_circle,
            color: AppColors.info,
          ),
        ),
        SizedBox(width: AppSpacing.md),
        Expanded(
          child: _StatCard(
            value: '2',
            label: '提醒',
            icon: CupertinoIcons.bell,
            color: AppColors.success,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(height: AppSpacing.sm),
          Text(value, style: AppText.title(context)),
          const SizedBox(height: 2),
          Text(label, style: AppText.caption(context)),
        ],
      ),
    );
  }
}

class _RunningCard extends StatelessWidget {
  const _RunningCard({required this.task});

  final StewardTask task;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ContentCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child: Text(task.title, style: AppText.subtitle(context))),
                const StatusPill('执行中', color: AppColors.info),
              ],
            ),
            const SizedBox(height: 4),
            Text(task.detail, style: AppText.caption(context)),
            const SizedBox(height: AppSpacing.md),
            MeterBar(
                value: task.progress ?? 0, color: AppColors.accent, height: 5),
            const SizedBox(height: 6),
            Row(
              children: [
                Text('步骤 ${task.stepsDone}/${task.stepsTotal}',
                    style: AppText.caption(context)),
                const Spacer(),
                Text('${((task.progress ?? 0) * 100).round()}%',
                    style: AppText.caption(context)
                        .copyWith(color: AppText.accentOf(context))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.items});

  final List<StewardTask> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const EmptyHint(
          text: '暂无即将到来的提醒', icon: CupertinoIcons.alarm);
    }
    return Column(
      children: items.asMap().entries.map((e) {
        final isLast = e.key == items.length - 1;
        final t = e.value;
        final failed = t.status == TaskStatus.failed;
        final dark = Theme.of(context).brightness == Brightness.dark;
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 30,
                child: Column(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(top: 6),
                      decoration: BoxDecoration(
                        color: failed ? AppColors.danger : AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 1.5,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: dark
                              ? AppColors.surfaceDarkAlt
                              : const Color(0xFFE0E0E5),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatDue(t.dueAt),
                        style: AppText.label(context).copyWith(
                          color: failed
                              ? AppColors.danger
                              : AppText.accentOf(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(t.title, style: AppText.body(context)),
                      const SizedBox(height: 2),
                      Text(t.detail, style: AppText.caption(context)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _DoneRow extends StatelessWidget {
  const _DoneRow({required this.task});

  final StewardTask task;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ContentCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            const Icon(CupertinoIcons.checkmark_circle,
                size: 18, color: AppColors.success),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(task.title,
                      style: AppText.body(context).copyWith(
                        decoration: TextDecoration.lineThrough,
                        color: AppText.bodyMuted(context).color,
                      )),
                  Text(task.detail, style: AppText.caption(context)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
