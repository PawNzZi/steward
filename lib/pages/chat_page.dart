import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../data/mock_data.dart';
import '../models/domain.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/chat_widgets.dart';
import '../widgets/common.dart';
import '../widgets/model_status_bar.dart';
import 'detail/conversation_list_page.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final store = context.conversations;
    final text = _controller.text.trim();
    if (text.isEmpty || _busy) return;
    _controller.clear();

    final convId = store.currentId;
    store.appendMessage(
      convId,
      ChatMessage(
        id: 'u${DateTime.now().microsecondsSinceEpoch}',
        role: ChatRole.user,
        text: text,
        timestamp: DateTime.now(),
      ),
    );
    setState(() => _busy = true);
    _scrollToEnd();

    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      store.appendMessage(
        convId,
        ChatMessage(
          id: 'a${DateTime.now().microsecondsSinceEpoch}',
          role: ChatRole.assistant,
          text: '已收到任务。当前为演示模式，接入本地模型后这里会展示真实的拆解与执行结果。',
          timestamp: DateTime.now(),
          steps: const ['解析指令', '匹配可用 SKILL', '等待模型推理'],
          toolCalls: const [
            ToolCall(
              name: 'runtime.status',
              summary: '检查本地模型与会话状态',
              status: ToolCallStatus.success,
              durationMs: 8,
              server: '本地',
            ),
          ],
        ),
      );
      if (mounted) setState(() => _busy = false);
      _scrollToEnd();
    });
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      builder: (context) {
        final store = context.conversations;
        final conv = store.current;
        final empty = conv.messages.isEmpty;

        return GlassScaffold(
          appBar: GlassAppBar(
            title: const Text('Steward'),
            actions: [
              GlassIconButton(
                icon: const Icon(CupertinoIcons.chat_bubble_2),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ConversationListPage(),
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.sm),
                  child: ModelStatusBar(
                    status: MockData.runtime(),
                    onTap: () => _showRuntimeSheet(context),
                  ),
                ),
                Expanded(
                  child: empty
                      ? _WelcomeView(onPick: (t) {
                          _controller.text = t;
                          _send();
                        })
                      : ListView(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(AppSpacing.lg,
                              AppSpacing.sm, AppSpacing.lg, 110),
                          children: [
                            _DateDivider(
                              label: conv.title.isEmpty ? '新对话' : conv.title,
                            ),
                            ...conv.messages
                                .map((m) => MessageBubble(message: m)),
                            if (_busy) const _TypingIndicator(),
                          ],
                        ),
                ),
              ],
            ),
          ),
          bodyOverlays: [
            _InputBar(
              controller: _controller,
              busy: _busy,
              onSend: _send,
              onVoice: () => _toast(context, '语音输入：接入后在本地识别，不上传'),
              onSkills: () => _toast(context, '技能面板：选择一个 SKILL 交给管家'),
            ),
          ],
        );
      },
    );
  }

  void _toast(BuildContext context, String text) {
    GlassToast.show(context, message: text);
  }

  void _showRuntimeSheet(BuildContext context) {
    GlassModalSheet.show(
      context: context,
      detents: const {GlassSheetDetent.large},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => const _RuntimeSheet(),
    );
  }
}

class _WelcomeView extends StatelessWidget {
  const _WelcomeView({required this.onPick});

  final ValueChanged<String> onPick;

  static const _suggestions = [
    ('整理今天的邮件并生成摘要', Icons.mail_outline),
    ('看看我这周的健康数据', Icons.monitor_heart_outlined),
    ('把明天下午的会议提前提醒', Icons.alarm),
    ('统计本周拦截了多少垃圾短信', Icons.shield_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, 120),
      children: [
        Center(
          child: Icon(Icons.blur_on,
              size: 40, color: AppText.accentOf(context)),
        ),
        const SizedBox(height: AppSpacing.lg),
        Center(
          child: Text('有什么要交给我的？',
              style: AppText.title(context), textAlign: TextAlign.center),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text('一句话交代，我自己拆步骤执行。',
              style: AppText.caption(context), textAlign: TextAlign.center),
        ),
        const SizedBox(height: AppSpacing.xxl),
        ..._suggestions.map(
          (s) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: ContentCard(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.md),
              onTap: () => onPick(s.$1),
              child: Row(
                children: [
                  Icon(s.$2, size: 17, color: AppText.accentOf(context)),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(s.$1,
                        style: AppText.body(context).copyWith(fontSize: 14)),
                  ),
                  Icon(Icons.arrow_outward,
                      size: 14, color: AppText.caption(context).color),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DateDivider extends StatelessWidget {
  const _DateDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.lg),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: dark ? AppColors.surfaceDarkAlt : const Color(0xFFE9E9EE),
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Text(label, style: AppText.caption(context)),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: 4),
        const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text('本地推理中…', style: AppText.caption(context)),
      ],
    );
  }
}

/// 悬浮输入区：真实玻璃，浮在内容之上（iOS 26 的标准用法）。
class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.busy,
    required this.onSend,
    required this.onVoice,
    required this.onSkills,
  });

  final TextEditingController controller;
  final bool busy;
  final VoidCallback onSend;
  final VoidCallback onVoice;
  final VoidCallback onSkills;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
      child: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: GlassContainer.card(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    GlassIconButton(
                      icon: const Icon(CupertinoIcons.square_grid_2x2),
                      onPressed: onSkills,
                      size: 40,
                      surfaceStyle: GlassSurfaceStyle.solid,
                    ),
                    const SizedBox(width: 4),
                    GlassIconButton(
                      icon: const Icon(CupertinoIcons.mic),
                      onPressed: onVoice,
                      size: 40,
                      surfaceStyle: GlassSurfaceStyle.solid,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: GlassTextField(
                        controller: controller,
                        placeholder: '交代一件事，管家会自己拆解…',
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => onSend(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    GlassIconButton(
                      icon: Icon(busy
                          ? CupertinoIcons.hourglass
                          : CupertinoIcons.arrow_up),
                      onPressed: busy ? () {} : onSend,
                      size: 44,
                      style: GlassButtonStyle.prominent,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RuntimeSheet extends StatelessWidget {
  const _RuntimeSheet();

  @override
  Widget build(BuildContext context) {
    final s = MockData.runtime();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('运行时状态', style: AppText.title(context)),
              const Spacer(),
              StatusPill('运行中',
                  color: AppColors.success, icon: Icons.bolt),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          _kv(context, '模型', '${s.modelName} · ${s.quant}'),
          _kv(context, '解码速度', '${s.tokensPerSec} tok/s'),
          _kv(context, '内存占用', '${s.memoryMb} MB / ${s.memoryLimitMb} MB 上限'),
          _kv(context, '上下文', '${s.contextTokens} / ${s.contextLimit} tokens'),
          _kv(context, '热状态', s.thermal),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.accentDeep.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Text(
              '长时间推理会触发降频，速度可能下降 40% 以上。上下文越长，KV cache 占用越高。',
              style: AppText.caption(context)
                  .copyWith(color: AppText.accentOf(context)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kv(BuildContext context, String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Row(
          children: [
            SizedBox(width: 88, child: Text(k, style: AppText.label(context))),
            Expanded(
              child: Text(v,
                  style: AppText.body(context).copyWith(fontSize: 14),
                  textAlign: TextAlign.right),
            ),
          ],
        ),
      );
}
