import 'package:flutter/material.dart';

import '../models/domain.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// 顶部模型运行状态条：模型名、量化、速度、内存占用、上下文用量。
class ModelStatusBar extends StatelessWidget {
  const ModelStatusBar({super.key, required this.status, this.onTap});

  final RuntimeStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              const StatusDot(color: AppColors.success),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '${status.modelName} · ${status.quant}',
                  style: AppText.subtitle(context).copyWith(fontSize: 13.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${status.tokensPerSec.toStringAsFixed(1)} tok/s',
                style: AppText.mono(context).copyWith(fontSize: 11.5),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(Icons.memory,
                  size: 12, color: AppText.caption(context).color),
              const SizedBox(width: 4),
              Flexible(
                child: Text('${status.memoryMb}/${status.memoryLimitMb} MB',
                    style: AppText.caption(context).copyWith(fontSize: 11),
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(Icons.layers_outlined,
                  size: 12, color: AppText.caption(context).color),
              const SizedBox(width: 4),
              Flexible(
                child: Text('${status.contextTokens}/${status.contextLimit}',
                    style: AppText.caption(context).copyWith(fontSize: 11),
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text('温度 ${status.thermal}',
                  style: AppText.caption(context).copyWith(fontSize: 11)),
            ],
          ),
          const SizedBox(height: 6),
          MeterBar(
            value: status.memoryRatio,
            color: status.memoryRatio > 0.85
                ? AppColors.danger
                : AppColors.accent,
          ),
        ],
      ),
    );
  }
}
