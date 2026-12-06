import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'detail/sms_records_page.dart';
import 'detail/sms_rules_page.dart';

class SmsPage extends StatelessWidget {
  const SmsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      builder: (context) {
        final store = context.sms;
        final ruleCount = store.rules.length;
        final recordCount = store.records.length;

        return GlassScaffold(
          appBar: GlassAppBar(
            title: const Text('短信拦截'),
            actions: [
              GlassIconButton(
                icon: const Icon(CupertinoIcons.question_circle),
                onPressed: () => _showSetup(context),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xxl),
              children: [
                _StatBanner(total: recordCount, blocked: store.blockedCount),
                const SizedBox(height: AppSpacing.xl),
                const SectionTitle(title: '拦截方式'),
                ContentCard(
                  child: Column(
                    children: [
                      _ToggleRow(
                        icon: Icons.psychology_alt_outlined,
                        title: 'AI 语义判定',
                        subtitle: '过滤扩展内本地判定，不上传短信内容',
                        value: store.aiEnabled,
                        onChanged: store.setAi,
                      ),
                      const _RowDivider(),
                      _ToggleRow(
                        icon: CupertinoIcons.tag,
                        title: '关键词与规则',
                        subtitle: '毫秒级匹配，优先于 AI 执行',
                        value: store.keywordEnabled,
                        onChanged: store.setKeyword,
                      ),
                      const _RowDivider(),
                      _ToggleRow(
                        icon: CupertinoIcons.square_stack_3d_up,
                        title: '系统短信分类',
                        subtitle: '交易 / 推广 / 垃圾，由 iOS 分类文件夹承接',
                        value: true,
                        onChanged: (_) => GlassToast.show(
                          context,
                          message: '系统分类开关由「设置 → 信息」控制，App 内不可更改',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionTitle(title: '二级页'),
                _NavCard(
                  icon: CupertinoIcons.shield,
                  title: '拦截规则',
                  subtitle: '$ruleCount 条规则 · 关键词 / 正则 / 号码段',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const SmsRulesPage()),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _NavCard(
                  icon: CupertinoIcons.time,
                  title: '拦截记录',
                  subtitle: '$recordCount 条 · 仅保留分类与脱敏摘要',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const SmsRecordsPage()),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                ContentCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _hintHeader(context, CupertinoIcons.exclamationmark_triangle,
                          '系统限制说明', AppColors.warning),
                      const SizedBox(height: 8),
                      Text(
                        '过滤只对非通讯录发件人生效，仅处理短信 / 彩信 / RCS，不含 iMessage。'
                        '系统的处理方式是标记为过滤并归入分类文件夹，不会真正删除消息。'
                        '需在「设置 → 信息 → 短信过滤器」中开启。',
                        style: AppText.caption(context).copyWith(height: 1.6),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _hintHeader(context, CupertinoIcons.eye_slash,
                          '为什么拿不到短信原文', AppColors.info),
                      const SizedBox(height: 8),
                      Text(
                        '短信正文只在系统「信息」App 中可见。过滤扩展在判定短信的那一刻可以读到正文，'
                        '但判定完成后系统不会留存给第三方，因此 App 内无法展示历史原文。',
                        style: AppText.caption(context).copyWith(height: 1.6),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _hintHeader(
      BuildContext context, IconData icon, String text, Color color) {
    return Row(
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 6),
        Text(text,
            style: AppText.label(context).copyWith(color: color, fontSize: 12)),
      ],
    );
  }

  void _showSetup(BuildContext context) {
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
            Text('开启短信过滤', style: AppText.title(context)),
            const SizedBox(height: AppSpacing.lg),
            _step(context, '1', '打开系统「设置」'),
            _step(context, '2', '进入「信息」→「未知与垃圾信息」'),
            _step(context, '3', '选择 Steward 并开启过滤'),
            const SizedBox(height: AppSpacing.lg),
            Text(
              '开启后，短信由系统直接交给过滤扩展处理，Steward 主应用无需运行。',
              style: AppText.caption(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _step(BuildContext context, String n, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.accentDeep.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Text(n,
                style: AppText.caption(context)
                    .copyWith(color: AppText.accentOf(context))),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
              child: Text(text,
                  style: AppText.body(context).copyWith(fontSize: 14))),
        ],
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Divider(
      height: 24,
      color: dark ? AppColors.surfaceDarkAlt : const Color(0xFFE5E5EA),
    );
  }
}

class _NavCard extends StatelessWidget {
  const _NavCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.accentDeep.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Icon(icon, size: 19, color: AppText.accentOf(context)),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppText.subtitle(context).copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                Text(subtitle, style: AppText.caption(context)),
              ],
            ),
          ),
          Icon(CupertinoIcons.chevron_right,
              size: 16, color: AppText.caption(context).color),
        ],
      ),
    );
  }
}

class _StatBanner extends StatelessWidget {
  const _StatBanner({required this.total, required this.blocked});

  final int total;
  final int blocked;

  @override
  Widget build(BuildContext context) {
    return GlassContainer.card(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.shield_lefthalf_fill,
                  size: 18, color: AppText.accentOf(context)),
              const SizedBox(width: 6),
              Text('本周拦截',
                  style: AppText.label(context)
                      .copyWith(color: AppText.accentOf(context))),
              const Spacer(),
              const StatusDot(color: AppColors.success),
              const SizedBox(width: 6),
              Text('过滤已启用', style: AppText.caption(context)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$blocked',
                  style: AppText.display(context).copyWith(fontSize: 40)),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('条 / 共 $total 条', style: AppText.caption(context)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _miniStat(context, '关键词', '14', AppColors.info),
              const SizedBox(width: AppSpacing.xl),
              _miniStat(context, 'AI 判定', '27', AppColors.accent),
              const SizedBox(width: AppSpacing.xl),
              _miniStat(context, '误判申诉', '1', AppColors.warning),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(BuildContext context, String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.caption(context)),
        const SizedBox(height: 2),
        Text(value,
            style: AppText.subtitle(context)
                .copyWith(color: color, fontSize: 17)),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppText.bodyMuted(context).color),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: AppText.subtitle(context).copyWith(fontSize: 15)),
              const SizedBox(height: 2),
              Text(subtitle, style: AppText.caption(context)),
            ],
          ),
        ),
        GlassSwitch(value: value, onChanged: onChanged),
      ],
    );
  }
}
