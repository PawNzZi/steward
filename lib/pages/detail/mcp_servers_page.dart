import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../data/mock_data.dart';
import '../../models/domain.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// 二级页：MCP 服务器配置。
class McpServersPage extends StatefulWidget {
  const McpServersPage({super.key});

  @override
  State<McpServersPage> createState() => _McpServersPageState();
}

class _McpServersPageState extends State<McpServersPage> {
  late final List<McpServer> _servers = MockData.mcpServers();

  @override
  Widget build(BuildContext context) {
    final connected = _servers.where((s) => s.connected).length;
    final tools = _servers.fold<int>(0, (a, s) => a + s.toolCount);

    return GlassScaffold(
      appBar: GlassAppBar(
        title: const Text('MCP 服务器'),
        actions: [
          GlassIconButton(
            icon: const Icon(CupertinoIcons.add),
            onPressed: () => _showAdd(),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xxl),
          children: [
            Row(
              children: [
                Expanded(
                  child: _Stat(
                      value: '$connected',
                      label: '已连接',
                      color: AppColors.success),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _Stat(
                      value: '$tools',
                      label: '可用工具',
                      color: AppColors.accent),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _Stat(
                      value: '${_servers.length - connected}',
                      label: '未连接',
                      color: AppColors.danger),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionTitle(title: '已配置'),
            ..._servers.map((s) => _ServerCard(
                  server: s,
                  onToggle: () => setState(() {
                    final i = _servers.indexOf(s);
                    _servers[i] = McpServer(
                      id: s.id,
                      name: s.name,
                      endpoint: s.endpoint,
                      connected: !s.connected,
                      toolCount: s.toolCount,
                      authMode: s.authMode,
                    );
                  }),
                  onDelete: () => setState(() => _servers.remove(s)),
                )),
            const SizedBox(height: AppSpacing.xl),
            ContentCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(CupertinoIcons.info_circle,
                          size: 15, color: AppColors.info),
                      const SizedBox(width: 6),
                      Text('关于 MCP',
                          style: AppText.label(context)
                              .copyWith(color: AppColors.info, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'iOS 上无法启动本地进程，因此只支持远程 Streamable HTTP 服务器。'
                    '每个服务器的工具会在对话中按名称展示，远程返回的内容一律按不可信数据处理。',
                    style: AppText.caption(context).copyWith(height: 1.6),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAdd() {
    final name = TextEditingController();
    final url = TextEditingController(text: 'https://');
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
            Text('添加 MCP 服务器', style: AppText.title(context)),
            const SizedBox(height: AppSpacing.lg),
            GlassTextField(
              controller: name,
              placeholder: '名称，例如 calendar-mcp',
            ),
            const SizedBox(height: AppSpacing.md),
            GlassTextField(
              controller: url,
              placeholder: 'https://host/mcp',
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: GlassButton.custom(
                surfaceStyle: GlassSurfaceStyle.solid,
                color: AppColors.accentDeep,
                onTap: () {
                  if (url.text.trim().isEmpty) return;
                  setState(() {
                    _servers.insert(
                      0,
                      McpServer(
                        id: 'ms${DateTime.now().microsecondsSinceEpoch}',
                        name: name.text.trim().isEmpty
                            ? 'untitled-mcp'
                            : name.text.trim(),
                        endpoint: url.text.trim(),
                        connected: false,
                        toolCount: 0,
                      ),
                    );
                  });
                  Navigator.pop(context);
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: Text('保存',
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
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.color});

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppText.title(context).copyWith(color: color)),
          const SizedBox(height: 2),
          Text(label, style: AppText.caption(context)),
        ],
      ),
    );
  }
}

class _ServerCard extends StatelessWidget {
  const _ServerCard({
    required this.server,
    required this.onToggle,
    required this.onDelete,
  });

  final McpServer server;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final color = server.connected ? AppColors.success : AppColors.danger;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ContentCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusDot(color: color),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(server.name,
                      style: AppText.subtitle(context).copyWith(fontSize: 15)),
                ),
                GlassIconButton(
                  icon: const Icon(CupertinoIcons.ellipsis),
                  size: 34,
                  onPressed: () => showGlassConfirmationDialog<void>(
                    context: context,
                    title: server.name,
                    actions: [
                      GlassConfirmationDialogAction(
                        label: server.connected ? '断开连接' : '重新连接',
                        onPressed: onToggle,
                      ),
                      GlassConfirmationDialogAction(
                        label: '删除',
                        isDestructive: true,
                        onPressed: onDelete,
                      ),
                    ],
                    showCancelButton: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(server.endpoint,
                style: AppText.caption(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                StatusPill(server.connected ? '已连接' : '未连接', color: color),
                Pill(label: '${server.toolCount} 个工具', dense: true),
                Pill(label: server.authMode, dense: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
