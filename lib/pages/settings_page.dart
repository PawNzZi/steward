import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../data/mock_data.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'detail/conversation_list_page.dart';
import 'detail/mcp_servers_page.dart';
import 'detail/model_manager_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      builder: (context) {
        final models = context.models;
        final convs = context.conversations;
        final servers = MockData.mcpServers();
        final connected = servers.where((s) => s.connected).length;
        final tools = servers.fold<int>(0, (a, s) => a + s.toolCount);
        final active = models.active;

        return GlassScaffold(
          appBar: const GlassAppBar(title: Text('设置')),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xxl),
              children: [
                const SectionTitle(title: '核心配置'),
                _NavCard(
                  icon: CupertinoIcons.cube_box,
                  title: '模型管理',
                  subtitle:
                      '${active.name} · ${active.quant} · ${formatSize(active.sizeMb)}',
                  trailing: Pill(
                    label: '${active.tokensPerSec ?? '—'} tok/s',
                    dense: true,
                    color: AppText.accentOf(context),
                    background: AppColors.accentDeep.withValues(alpha: 0.16),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const ModelManagerPage()),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _NavCard(
                  icon: CupertinoIcons.antenna_radiowaves_left_right,
                  title: 'MCP 服务器',
                  subtitle: '$connected 个已连接 · $tools 个工具',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const McpServersPage()),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _NavCard(
                  icon: CupertinoIcons.chat_bubble_2,
                  title: '对话记录',
                  subtitle: '${convs.items.length} 个会话 · 保存在本机',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const ConversationListPage()),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionTitle(title: '系统集成'),
                ContentCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _NavRow(
                        icon: CupertinoIcons.mic,
                        title: '语音唤醒与听写',
                        subtitle: '通过快捷指令 / 操作按钮唤起',
                        onTap: () {},
                      ),
                      const _RowDivider(),
                      _NavRow(
                        icon: CupertinoIcons.bell,
                        title: '通知与提醒',
                        subtitle: '执行完成与定时提醒',
                        onTap: () {},
                      ),
                      const _RowDivider(),
                      _NavRow(
                        icon: CupertinoIcons.square_grid_2x2,
                        title: '桌面小组件',
                        subtitle: '任务进度与拦截统计',
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionTitle(title: '数据与隐私'),
                ContentCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _NavRow(
                        icon: CupertinoIcons.lock_shield,
                        title: '推理不联网',
                        subtitle: '所有对话在本机模型完成',
                        trailing: const StatusPill('已开启',
                            color: AppColors.success),
                        onTap: () {},
                      ),
                      const _RowDivider(),
                      _NavRow(
                        icon: CupertinoIcons.trash,
                        title: '清除对话记录',
                        subtitle: '删除本机保存的会话',
                        onTap: () => _confirmClear(context),
                        danger: true,
                      ),
                      const _RowDivider(),
                      _NavRow(
                        icon: CupertinoIcons.doc_text,
                        title: '隐私政策与数据说明',
                        subtitle: '短信与健康数据仅本地处理',
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Center(
                  child: Text('Steward 0.1.0 · 构建 1',
                      style: AppText.caption(context)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmClear(BuildContext context) {
    showGlassConfirmationDialog<void>(
      context: context,
      title: '清除所有对话',
      message: '本机保存的全部会话将被删除，无法恢复。',
      actions: [
        GlassConfirmationDialogAction(
          label: '清除',
          isDestructive: true,
          onPressed: () {
            final store = context.conversations;
            for (final c in store.items.toList()) {
              store.delete(c.id);
            }
          },
        ),
      ],
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Divider(
      height: 1,
      indent: 52,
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
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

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
                Text(subtitle,
                    style: AppText.caption(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          ?trailing,
          const SizedBox(width: 4),
          Icon(CupertinoIcons.chevron_right,
              size: 16, color: AppText.caption(context).color),
        ],
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Row(
            children: [
              Icon(icon,
                  size: 19,
                  color: danger
                      ? AppColors.danger
                      : AppText.bodyMuted(context).color),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: AppText.subtitle(context).copyWith(
                          fontSize: 15,
                          color: danger ? AppColors.danger : null,
                        )),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppText.caption(context)),
                  ],
                ),
              ),
              trailing ??
                  Icon(CupertinoIcons.chevron_right,
                      size: 16, color: AppText.caption(context).color),
            ],
          ),
        ),
      ),
    );
  }
}
