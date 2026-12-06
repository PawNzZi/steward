import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../models/domain.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// 二级页：拦截规则管理。
class SmsRulesPage extends StatelessWidget {
  const SmsRulesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      builder: (context) {
        final store = context.sms;
        return GlassScaffold(
          appBar: GlassAppBar(
            title: const Text('拦截规则'),
            actions: [
              GlassIconButton(
                icon: const Icon(CupertinoIcons.add),
                onPressed: () => _showAdd(context),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xxl),
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.md),
                  child: Text('规则在过滤扩展内执行，毫秒级返回，优先于 AI 判定。',
                      style: AppText.caption(context)),
                ),
                if (store.rules.isEmpty)
                  const EmptyHint(
                    text: '还没有规则\n关键词和号段规则最省电也最快',
                    icon: CupertinoIcons.doc_text,
                  )
                else
                  ...store.rules.map((r) => _RuleCard(
                        rule: r,
                        onDelete: () => store.removeRule(r.id),
                      )),
                const SizedBox(height: AppSpacing.xl),
                ContentCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('规则怎么写', style: AppText.label(context)),
                      const SizedBox(height: 8),
                      _example(context, '关键词', '退订回 T'),
                      _example(context, '正则', '积分..清零'),
                      _example(context, '号码段', '1069*'),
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

  Widget _example(BuildContext context, String kind, String pattern) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
              width: 52, child: Text(kind, style: AppText.caption(context))),
          Text(pattern, style: AppText.mono(context)),
        ],
      ),
    );
  }

  void _showAdd(BuildContext context) {
    final controller = TextEditingController();
    var kind = BlockRuleKind.keyword;
    GlassModalSheet.show(
      context: context,
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('新建规则', style: AppText.title(sheetCtx)),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final k in BlockRuleKind.values)
                    GlassToggle.button(
                      value: kind == k,
                      surfaceStyle: GlassSurfaceStyle.solid,
                      label: switch (k) {
                        BlockRuleKind.keyword => '关键词',
                        BlockRuleKind.regex => '正则',
                        BlockRuleKind.sender => '号码段',
                      },
                      onChanged: (_) => setSheetState(() => kind = k),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              GlassTextField(
                controller: controller,
                placeholder: '输入匹配内容',
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: GlassButton.custom(
                  surfaceStyle: GlassSurfaceStyle.solid,
                  color: AppColors.accentDeep,
                  onTap: () {
                    final p = controller.text.trim();
                    if (p.isEmpty) return;
                    context.sms.addRule(p, kind);
                    Navigator.pop(sheetCtx);
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Center(
                      child: Text('保存规则',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.rule, required this.onDelete});

  final BlockRule rule;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final label = switch (rule.kind) {
      BlockRuleKind.keyword => '关键词',
      BlockRuleKind.regex => '正则',
      BlockRuleKind.sender => '号码段',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: GlassListTile(
        title: Text(rule.pattern,
            style: AppText.mono(context).copyWith(fontSize: 13),
            overflow: TextOverflow.ellipsis),
        subtitle: Row(
          children: [
            Pill(label: label, dense: true),
            const SizedBox(width: 6),
            Text('已命中 ${rule.hits} 次', style: AppText.caption(context)),
          ],
        ),
        trailing: GlassIconButton(
          icon: const Icon(CupertinoIcons.trash),
          size: 34,
          onPressed: onDelete,
        ),
        trailingSwipeActions: [
          GlassSwipeAction(
            icon: const Icon(CupertinoIcons.trash),
            label: const Text('删除'),
            isDestructive: true,
            onTap: onDelete,
          ),
        ],
      ),
    );
  }
}
