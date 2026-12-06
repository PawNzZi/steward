import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../data/mock_data.dart';
import '../../models/domain.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// 二级页：模型管理（在线下载、切换当前模型、删除本地文件）。
class ModelManagerPage extends StatelessWidget {
  const ModelManagerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      builder: (context) {
        final store = context.models;
        final downloaded = store.downloaded;
        final library = store.models
            .where((m) => m.status == ModelStatus.notDownloaded)
            .toList();

        return GlassScaffold(
          appBar: GlassAppBar(
            title: const Text('模型管理'),
            actions: [
              GlassIconButton(
                icon: const Icon(CupertinoIcons.link),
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
                _ActiveModelCard(model: store.active),
                const SizedBox(height: AppSpacing.xl),
                SectionTitle(
                  title: '已下载',
                  trailing: Text('${downloaded.length} 个',
                      style: AppText.caption(context)),
                ),
                if (downloaded.isEmpty)
                  const EmptyHint(
                    text: '还没有下载任何模型\n从下方模型库中选择一个开始',
                    icon: CupertinoIcons.tray,
                  )
                else
                  ...downloaded.map((m) => _ModelTile(
                        model: m,
                        active: m.id == store.activeId,
                        onAction: () => _handlePrimary(context, m),
                        onDelete: m.status == ModelStatus.ready
                            ? () => _confirmDelete(context, m)
                            : null,
                        onSelect: m.status == ModelStatus.ready
                            ? () => store.select(m.id)
                            : null,
                      )),
                const SizedBox(height: AppSpacing.xl),
                const SectionTitle(title: '模型库 · 从 HuggingFace 下载'),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.md),
                  child: Text(
                    '只推荐 GGUF 格式、中文可用的 4-bit 量化模型。下载会断点续传并校验 SHA256。',
                    style: AppText.caption(context),
                  ),
                ),
                ...library.map((m) => _ModelTile(
                      model: m,
                      active: false,
                      showOnlyDownload: true,
                      onAction: () => store.download(m.id),
                    )),
                const SizedBox(height: AppSpacing.lg),
                const _StorageHint(),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handlePrimary(BuildContext context, LocalModel m) {
    final store = context.models;
    switch (m.status) {
      case ModelStatus.downloading:
        store.pause(m.id);
      case ModelStatus.ready:
        store.select(m.id);
      default:
        store.download(m.id);
    }
  }

  void _showImport(BuildContext context) {
    final controller = TextEditingController(
        text: 'https://huggingface.co/unsloth/Qwen3-1.7B-GGUF');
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
            Text('从 HuggingFace 添加', style: AppText.title(context)),
            const SizedBox(height: AppSpacing.md),
            Text(
              '粘贴模型仓库地址，会列出其中所有 .gguf 文件供你选择。国内网络可能需要配置镜像或代理。',
              style: AppText.bodyMuted(context),
            ),
            const SizedBox(height: AppSpacing.lg),
            GlassTextField(
              controller: controller,
              placeholder: 'huggingface.co/<repo>',
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: GlassButton.custom(
                surfaceStyle: GlassSurfaceStyle.solid,
                color: AppColors.accentDeep,
                onTap: () {
                  Navigator.pop(context);
                  GlassToast.show(
                    context,
                    message: '已记录地址，下载器接入后即可拉取仓库文件列表',
                  );
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: Text('读取仓库',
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

  void _confirmDelete(BuildContext context, LocalModel m) {
    showGlassConfirmationDialog<void>(
      context: context,
      title: '删除模型文件',
      message: '将删除本地 ${formatSize(m.sizeMb)} 的 ${m.name} ${m.quant}，之后可以重新下载。',
      actions: [
        GlassConfirmationDialogAction(
          label: '删除',
          isDestructive: true,
          onPressed: () => context.models.remove(m.id),
        ),
      ],
    );
  }
}

class _ActiveModelCard extends StatelessWidget {
  const _ActiveModelCard({required this.model});

  final LocalModel model;

  @override
  Widget build(BuildContext context) {
    return GlassContainer.card(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const StatusDot(color: AppColors.success),
              const SizedBox(width: 6),
              Text('当前使用',
                  style: AppText.label(context)
                      .copyWith(color: AppText.accentOf(context))),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(model.name, style: AppText.title(context)),
          const SizedBox(height: 2),
          Text('${model.quant} · ${formatSize(model.sizeMb)}',
              style: AppText.caption(context)),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _metric(context, CupertinoIcons.bolt,
                  '${model.tokensPerSec ?? '—'} tok/s'),
              const SizedBox(width: AppSpacing.lg),
              _metric(context, CupertinoIcons.device_phone_portrait,
                  '${model.memoryMb ?? '—'} MB'),
              const SizedBox(width: AppSpacing.lg),
              _metric(context, CupertinoIcons.square_stack_3d_up,
                  '${model.contextLength ?? '—'} ctx'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metric(BuildContext context, IconData icon, String text) => Row(
        children: [
          Icon(icon, size: 13, color: AppText.caption(context).color),
          const SizedBox(width: 4),
          Text(text, style: AppText.caption(context)),
        ],
      );
}

class _ModelTile extends StatelessWidget {
  const _ModelTile({
    required this.model,
    required this.active,
    required this.onAction,
    this.onDelete,
    this.onSelect,
    this.showOnlyDownload = false,
  });

  final LocalModel model;
  final bool active;
  final VoidCallback onAction;
  final VoidCallback? onDelete;
  final VoidCallback? onSelect;
  final bool showOnlyDownload;

  @override
  Widget build(BuildContext context) {
    final m = model;
    final downloading = m.status == ModelStatus.downloading;
    final paused = m.status == ModelStatus.paused;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ContentCard(
        onTap: onSelect,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    m.name,
                    style: AppText.subtitle(context).copyWith(fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (active)
                  StatusPill('使用中',
                      color: AppText.accentOf(context)),
                GlassIconButton(
                  icon: Icon(showOnlyDownload
                      ? CupertinoIcons.tray_arrow_down
                      : CupertinoIcons.ellipsis),
                  size: 34,
                  onPressed: onDelete ?? onAction,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 40, top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${m.quant} · ${formatSize(m.sizeMb)}'
                    '${m.contextLength != null ? ' · ${m.contextLength} 上下文' : ''}',
                    style: AppText.caption(context),
                  ),
                  if (m.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(m.description,
                        style: AppText.caption(context).copyWith(height: 1.5)),
                  ],
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(CupertinoIcons.link,
                          size: 11, color: AppText.caption(context).color),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          m.hfUrl,
                          style: AppText.mono(context).copyWith(fontSize: 10.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (downloading || paused) ...[
                    const SizedBox(height: AppSpacing.md),
                    MeterBar(
                      value: m.progress,
                      color: paused ? AppColors.warning : AppColors.info,
                      height: 5,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          '${(m.progress * 100).toStringAsFixed(0)}% · '
                          '${formatSize((m.sizeMb * m.progress).round())} / ${formatSize(m.sizeMb)}',
                          style: AppText.caption(context),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: onAction,
                          child: Text(
                            paused ? '继续' : '暂停',
                            style: AppText.caption(context).copyWith(
                              color: AppText.accentOf(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else if (showOnlyDownload) ...[
                    const SizedBox(height: AppSpacing.md),
                    GlassButton.custom(
                      surfaceStyle: GlassSurfaceStyle.solid,
                      color: AppColors.accentDeep,
                      onTap: onAction,
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(CupertinoIcons.cloud_download,
                                size: 14, color: Colors.white),
                            SizedBox(width: 5),
                            Text('下载',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorageHint extends StatelessWidget {
  const _StorageHint();

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(CupertinoIcons.folder,
                  size: 15, color: AppColors.warning),
              const SizedBox(width: 6),
              Text('存储与内存',
                  style: AppText.label(context)
                      .copyWith(color: AppColors.warning, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '模型文件保存在 App 沙盒，删除 App 会一并清除。'
            '加载后的实际内存约为文件大小的 1.1–1.5 倍，4B 以上建议先在真机确认内存上限。',
            style: AppText.caption(context).copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }
}
