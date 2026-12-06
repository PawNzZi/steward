import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../models/domain.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'detail/health_report_page.dart';

class SkillsPage extends StatelessWidget {
  const SkillsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      builder: (context) {
        final store = context.skills;
        final skills = store.skills;
        return GlassScaffold(
          appBar: GlassAppBar(
            title: const Text('技能库'),
            actions: [
              GlassIconButton(
                icon: const Icon(CupertinoIcons.tray_arrow_down),
                onPressed: () => _showImport(context),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xxl),
              children: [
                GlassContainer.card(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.accentDeep.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        child: Icon(CupertinoIcons.square_stack_3d_up,
                            color: AppText.accentOf(context), size: 20),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                '已启用 ${store.enabledCount} / ${skills.length}',
                                style: AppText.subtitle(context)
                                    .copyWith(fontSize: 15)),
                            const SizedBox(height: 2),
                            Text(
                              'SKILL 以声明式定义工具白名单与参数模板，模型只负责选择与填参。',
                              style: AppText.caption(context),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                ...skills.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _SkillCard(
                      skill: s,
                      onToggle: (v) => store.toggle(s.id, v),
                      onTap: () => _showDetail(context, s),
                      onRequest: () => _request(context, s),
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

  Future<void> _request(BuildContext context, SkillItem s) async {
    final store = context.skills;
    final ok = await GlassDialog.show<bool>(
      context: context,
      title: '「${s.name}」请求授权',
      message: s.id == 's4'
          ? '读取健康数据（步数、睡眠、心率、活动能量）用于生成本地周报。数据不出设备，可随时在系统设置中撤销。'
          : '授权后该技能可在对话中被调用：${s.permissions.join('、')}。',
      actions: [
        GlassDialogAction(
          label: '不允许',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        GlassDialogAction(
          label: '允许',
          isPrimary: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
    if (ok != true || !context.mounted) return;
    await store.requestPermission(s.id);
    if (!context.mounted) return;
    GlassToast.show(context, message: '已授权「${s.name}」');
  }

  void _showImport(BuildContext context) {
    GlassModalSheet.show(
      context: context,
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('导入 SKILL', style: AppText.title(context)),
            const SizedBox(height: AppSpacing.md),
            Text(
              '支持导入 SKILL.md + 资源包的压缩文件。导入前会解析并展示申请的权限，确认后才会启用。',
              style: AppText.bodyMuted(context),
            ),
            const SizedBox(height: AppSpacing.xl),
            _importOption(
              context,
              icon: CupertinoIcons.archivebox,
              title: '从「文件」选择 .zip',
              subtitle: '离线导入，不需要网络',
              onTap: () {
                Navigator.pop(context);
                GlassToast.show(
                    context, message: '文件选择器接入后即可导入');
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _importOption(
              context,
              icon: CupertinoIcons.link,
              title: '从链接安装',
              subtitle: '粘贴 .skill 链接，当前未开放',
              disabled: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _importOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    bool disabled = false,
  }) {
    return ContentCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon,
              size: 20,
              color: disabled
                  ? AppText.caption(context).color
                  : AppText.accentOf(context)),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppText.subtitle(context).copyWith(
                        fontSize: 15,
                        color: disabled
                            ? AppText.caption(context).color
                            : null)),
                Text(subtitle, style: AppText.caption(context)),
              ],
            ),
          ),
          if (!disabled)
            Icon(CupertinoIcons.chevron_right,
                size: 16, color: AppText.caption(context).color),
        ],
      ),
    );
  }

  void _showDetail(BuildContext context, SkillItem s) {
    final store = context.skills;
    GlassModalSheet.show(
      context: context,
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(s.icon, color: AppText.accentOf(context), size: 22),
                const SizedBox(width: AppSpacing.md),
                Text(s.name, style: AppText.title(context)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(s.description, style: AppText.bodyMuted(context)),
            const SizedBox(height: AppSpacing.xl),
            Text('申请的权限', style: AppText.label(context)),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: s.permissions
                  .map((p) => Pill(
                        label: p,
                        icon: CupertinoIcons.lock,
                        dense: false,
                      ))
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              s.permissionState == PermissionState.granted
                  ? (s.permissionDetail ?? '已授权')
                  : '尚未授权',
              style: AppText.caption(context).copyWith(
                color: s.permissionState == PermissionState.granted
                    ? AppColors.success
                    : AppColors.warning,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: GlassButton.custom(
                onTap: () {
                  Navigator.pop(context);
                  if (s.id == 's4') {
                    Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => const HealthReportPage()));
                  } else {
                    store.toggle(s.id, !s.enabled);
                  }
                },
                surfaceStyle: GlassSurfaceStyle.solid,
                color: AppColors.accentDeep,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: Text(
                      s.id == 's4'
                          ? '查看健康周报'
                          : (s.enabled ? '停用该技能' : '启用该技能'),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              '所有权限调用都会在对话中以工具卡片展示，危险操作需要二次确认。',
              style: AppText.caption(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkillCard extends StatelessWidget {
  const _SkillCard({
    required this.skill,
    required this.onToggle,
    required this.onTap,
    required this.onRequest,
  });

  final SkillItem skill;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final on = skill.enabled;
    final needsPermission = skill.permissionState != PermissionState.granted;

    return ContentCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: on
                      ? AppColors.accentDeep.withValues(alpha: 0.16)
                      : (dark ? AppColors.surfaceDarkAlt : AppColors.surfaceLightAlt),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Icon(
                  skill.icon,
                  size: 21,
                  color: on
                      ? AppText.accentOf(context)
                      : AppText.caption(context).color,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      skill.name,
                      style: AppText.subtitle(context).copyWith(
                        fontSize: 15,
                        color: on ? null : AppText.bodyMuted(context).color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      skill.description,
                      style: AppText.caption(context),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              GlassSwitch(value: on, onChanged: onToggle),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final p in skill.permissions)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Pill(label: p, dense: true),
                ),
              const Spacer(),
              if (needsPermission)
                GestureDetector(
                  onTap: onRequest,
                  child: const StatusPill('申请权限',
                      color: AppColors.accent, icon: CupertinoIcons.lock_open),
                )
              else
                StatusPill(
                  skill.id == 's4' ? '已授权 · 查看周报' : '已授权',
                  color: AppColors.success,
                  icon: CupertinoIcons.checkmark,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
