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
import '../services/llm_engine.dart';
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
  DateTime _lastAutoScroll = DateTime.fromMillisecondsSinceEpoch(0);

  static const _systemPrompt = '你是 Steward，一个完全在本机运行的私人助理。'
      '回答简洁、可执行；涉及本机数据的操作要说明做不到的部分，不要编造已经执行过的动作。';

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final store = context.conversations;
    final models = context.models;
    final llm = context.llm;
    final text = _controller.text.trim();
    if (text.isEmpty || _busy) return;
    _controller.clear();

    final convId = store.currentId;
    final now = DateTime.now();
    store.appendMessage(
      convId,
      ChatMessage(
        id: 'u${now.microsecondsSinceEpoch}',
        role: ChatRole.user,
        text: text,
        timestamp: now,
      ),
    );
    setState(() => _busy = true);
    _scrollToEnd();

    // 送给模型的历史：本会话里除最后这条用户消息之外的内容 + 本次输入。
    final history = store.messagesOf(convId);
    final turns = <LlmMessage>[
      for (final m in history.take(history.length - 1))
        if (m.text.trim().isNotEmpty)
          LlmMessage(m.role == ChatRole.assistant ? 'assistant' : 'user', m.text),
      LlmMessage('user', text),
    ];

    String? assistantId;
    try {
      final model = models.active;
      if (model.status != ModelStatus.ready) {
        throw const LlmUnavailable('还没有可用的本地模型：去「设置 → 模型管理」下载一个，再回来对话。');
      }

      final stream = llm.generate(
        LlmRequest(
          modelId: model.id,
          modelName: model.name,
          modelPath: models.storage
              .fileFor(id: model.id, filename: model.filename)
              .path,
          messages: turns,
          systemPrompt: _systemPrompt,
          // 上下文别开太大：4B 模型 8k 上下文的 KV cache 在手机上很容易 OOM。
          contextSize: (model.contextLength ?? 4096).clamp(1024, 4096),
          maxTokens: 512,
        ),
      );

      await for (final piece in stream) {
        if (!mounted) break;
        if (assistantId == null) {
          final msg = ChatMessage(
            id: 'a${DateTime.now().microsecondsSinceEpoch}',
            role: ChatRole.assistant,
            text: piece,
            timestamp: DateTime.now(),
          );
          store.appendMessage(convId, msg);
          assistantId = msg.id;
        } else {
          store.appendMessageText(convId, assistantId, piece);
        }
        _autoScroll();
      }

      if (assistantId == null) {
        _appendAssistantNote(store, convId, '（模型没有返回内容，换个问法试试）');
      }
    } on LlmUnavailable catch (e) {
      _appendAssistantNote(store, convId, e.message);
    } catch (e) {
      _appendAssistantNote(store, convId, '推理失败：$e');
    } finally {
      if (mounted) setState(() => _busy = false);
      _scrollToEnd();
    }
  }

  void _appendAssistantNote(ConversationStore store, String convId, String text) {
    store.appendMessage(
      convId,
      ChatMessage(
        id: 'a${DateTime.now().microsecondsSinceEpoch}',
        role: ChatRole.assistant,
        text: text,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// 流式输出时按 120ms 节流自动滚到底，避免每个 token 都打断用户手势。
  void _autoScroll() {
    final now = DateTime.now();
    if (now.difference(_lastAutoScroll).inMilliseconds < 120) return;
    _lastAutoScroll = now;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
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

        return TabShell(
          // 页面自己带顶栏，body 是 Column（不是「自带顶部 padding 的滚动
          // 视图」），所以要让 scaffold 把 body 摆在顶栏下沿：extendBody:false。
          // 用默认的 extendBody:true 时 body 会铺满全屏、顶栏被内容压住。
          extendBody: false,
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
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg,
                    AppSpacing.xs, AppSpacing.lg, AppSpacing.sm),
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
                        padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 110),
                        children: [
                          _DateDivider(
                            label: conv.title.isEmpty ? '新对话' : conv.title,
                          ),
                          ...conv.messages.map((m) => MessageBubble(message: m)),
                          if (_busy) const _TypingIndicator(),
                        ],
                      ),
              ),
            ],
          ),
          overlays: [
            _InputBar(
              controller: _controller,
              busy: _busy,
              onSend: _send,
              onStop: () => context.llm.cancel(),
              onVoice: () => _toast(context, '语音输入：接入后在本地识别，不上传'),
              onSkills: () => _toast(context, '技能面板：选择一个 SKILL 交给管家'),
            ),
          ],
          bottomInset: 74 + MediaQuery.paddingOf(context).bottom,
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
    required this.onStop,
    required this.onVoice,
    required this.onSkills,
  });

  final TextEditingController controller;
  final bool busy;
  final VoidCallback onSend;
  final VoidCallback onStop;
  final VoidCallback onVoice;
  final VoidCallback onSkills;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: GlassContainer.card(
          padding: const EdgeInsets.all(AppSpacing.sm),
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
                  Flexible(
                    child: GlassTextField(
                      controller: controller,
                      placeholder: '说点什么…',
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  GlassIconButton(
                    icon: Icon(busy ? CupertinoIcons.stop : CupertinoIcons.arrow_up),
                    onPressed: busy ? onStop : onSend,
                    size: 44,
                    style: GlassButtonStyle.prominent,
                  ),
                ],
              ),
            ],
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
