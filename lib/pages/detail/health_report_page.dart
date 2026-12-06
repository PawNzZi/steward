import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// 二级页：健康周报（数据来自 HealthKit）。
class HealthReportPage extends StatelessWidget {
  const HealthReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final health = MockData.health();
    final stepRatio = (health.steps / health.stepsGoal).clamp(0.0, 1.0);

    return GlassScaffold(
      appBar: GlassAppBar(
        title: const Text('健康周报'),
        actions: [
          GlassIconButton(
            icon: const Icon(CupertinoIcons.refresh),
            onPressed: () => GlassToast.show(
              context,
              message: '已请求 HealthKit 最新数据',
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
            ContentCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  const Icon(CupertinoIcons.checkmark_shield,
                      size: 16, color: AppColors.success),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '已授权读取：步数、睡眠、静息心率、活动能量',
                      style: AppText.caption(context).copyWith(height: 1.5),
                    ),
                  ),
                  Text(formatRelative(health.updatedAt),
                      style: AppText.caption(context)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: _CircleStat(
                    value: '${health.steps}',
                    unit: '步',
                    label: '今日步数',
                    ratio: stepRatio,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _CircleStat(
                    value: health.sleepHours.toStringAsFixed(1),
                    unit: '小时',
                    label: '最近睡眠',
                    ratio: (health.sleepHours / 8).clamp(0.0, 1.0),
                    color: AppColors.info,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _Param(
                    icon: CupertinoIcons.heart,
                    label: '静息心率',
                    value: '${health.restingHeartRate}',
                    unit: 'bpm',
                    hint: '较上周 +2',
                    color: AppColors.danger,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _Param(
                    icon: CupertinoIcons.flame,
                    label: '活动能量',
                    value: '${health.activeEnergyKcal}',
                    unit: 'kcal',
                    hint: '目标 500',
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionTitle(title: '管家生成的小结'),
            GlassContainer.card(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.blur_on,
                          size: 16, color: AppText.accentOf(context)),
                      const SizedBox(width: 6),
                      Text('由本地模型生成',
                          style: AppText.label(context)
                              .copyWith(color: AppText.accentOf(context))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '最近 7 天平均睡眠 6.8 小时，比上周少 0.4 小时；'
                    '周三、周四不足 6 小时，这两天静息心率分别高出均值 3 和 4 bpm。'
                    '建议把入睡时间提前 30 分钟，连续保持 3 天再看趋势。',
                    style: AppText.body(context)
                        .copyWith(fontSize: 14, height: 1.8),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            ContentCard(
              child: Text(
                '健康数据只在本机读取与处理，不会上传。可随时在「设置 → 隐私与安全性 → 健康」中撤销授权。',
                style: AppText.caption(context).copyWith(height: 1.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleStat extends StatelessWidget {
  const _CircleStat({
    required this.value,
    required this.unit,
    required this.label,
    required this.ratio,
    required this.color,
  });

  final String value;
  final String unit;
  final String label;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      child: Column(
        children: [
          SizedBox(
            width: 96,
            height: 96,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: CircularProgressIndicator(
                    value: ratio,
                    strokeWidth: 7,
                    backgroundColor:
                        Theme.of(context).brightness == Brightness.dark
                            ? AppColors.surfaceDarkAlt
                            : const Color(0xFFE5E5EA),
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(value, style: AppText.title(context)),
                    Text(unit, style: AppText.caption(context)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(label, style: AppText.label(context)),
        ],
      ),
    );
  }
}

class _Param extends StatelessWidget {
  const _Param({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.hint,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final String hint;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: AppSpacing.sm),
          Text(label, style: AppText.caption(context)),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(value, style: AppText.title(context)),
              const SizedBox(width: 3),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(unit, style: AppText.caption(context)),
              ),
            ],
          ),
          Text(hint, style: AppText.caption(context).copyWith(color: color)),
        ],
      ),
    );
  }
}
