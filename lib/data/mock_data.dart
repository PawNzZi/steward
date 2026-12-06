import 'package:flutter/material.dart';

import '../models/domain.dart';

/// 演示数据。接入真实 runtime 后整体替换。
class MockData {
  MockData._();

  static final DateTime _now = DateTime.now();

  static RuntimeStatus runtime() => RuntimeStatus(
        modelName: 'Qwen3-1.7B',
        quant: 'Q4_K_M',
        tokensPerSec: 38.4,
        memoryMb: 1180,
        memoryLimitMb: 2072,
        thermal: '正常',
        contextTokens: 1830,
        contextLimit: 4096,
      );

  static HealthSummary health() => HealthSummary(
        steps: 7420,
        stepsGoal: 10000,
        sleepHours: 6.8,
        restingHeartRate: 61,
        activeEnergyKcal: 412,
        updatedAt: _now.subtract(const Duration(minutes: 25)),
      );

  // ---------------------------------------------------------------- 会话

  static List<Conversation> conversations() => [
        Conversation(
          id: 'c1',
          title: '整理项目评审会材料',
          updatedAt: _now.subtract(const Duration(minutes: 3)),
          pinned: true,
          messages: [
            ChatMessage(
              id: 'm1',
              role: ChatRole.user,
              text: '帮我看看明天下午的会，把相关邮件和附件整理成一个摘要，然后设个提前 30 分钟的提醒。',
              timestamp: _now.subtract(const Duration(minutes: 6)),
            ),
            ChatMessage(
              id: 'm2',
              role: ChatRole.assistant,
              text: '已整理好明天 14:00 的项目评审会，摘要 3 条，提醒已设为 13:30。',
              timestamp: _now.subtract(const Duration(minutes: 5)),
              steps: const [
                '拆解任务：查日程 → 拉邮件 → 摘要 → 建提醒',
                '读取日历事件 3 条，锁定「项目评审会」',
                '检索相关邮件 5 封，含 2 个附件',
              ],
              toolCalls: const [
                ToolCall(
                  name: 'calendar.events',
                  summary: '查询 2026-12-07 14:00 附近事件',
                  status: ToolCallStatus.success,
                  durationMs: 42,
                  server: 'caldav-mcp',
                ),
                ToolCall(
                  name: 'mail.search',
                  summary: '标题含「评审」的邮件，近 7 天',
                  status: ToolCallStatus.success,
                  durationMs: 318,
                  server: 'mail-mcp',
                  output: '命中 5 封，附件 2 个（评审材料.pdf / 排期.xlsx）',
                ),
                ToolCall(
                  name: 'reminders.create',
                  summary: '「项目评审会」提前 30 分钟',
                  status: ToolCallStatus.success,
                  durationMs: 27,
                  server: 'reminders-mcp',
                ),
              ],
            ),
            ChatMessage(
              id: 'm3',
              role: ChatRole.user,
              text: '顺便把本周的垃圾短信统计一下，看看 AI 判定了多少条。',
              timestamp: _now.subtract(const Duration(minutes: 2)),
            ),
            ChatMessage(
              id: 'm4',
              role: ChatRole.assistant,
              text: '本周共处理 96 条非通讯录短信，拦截 41 条，其中 AI 判定 27 条、关键词 14 条。',
              timestamp: _now.subtract(const Duration(seconds: 40)),
              steps: const ['读取本地判定统计', '按来源与判定方式聚合'],
              toolCalls: const [
                ToolCall(
                  name: 'sms.stats',
                  summary: '本周拦截统计',
                  status: ToolCallStatus.success,
                  durationMs: 12,
                  server: '本地',
                ),
              ],
            ),
          ],
        ),
        Conversation(
          id: 'c2',
          title: '本周健康数据小结',
          updatedAt: _now.subtract(const Duration(hours: 5)),
          messages: [
            ChatMessage(
              id: 'm5',
              role: ChatRole.user,
              text: '我这周睡得怎么样？',
              timestamp: _now.subtract(const Duration(hours: 6)),
            ),
            ChatMessage(
              id: 'm6',
              role: ChatRole.assistant,
              text: '平均 6.8 小时，比上周少 0.4 小时。周三和周四不足 6 小时，日间静息心率略高。',
              timestamp: _now.subtract(const Duration(hours: 5)),
            ),
          ],
        ),
        Conversation(
          id: 'c3',
          title: '翻译一段技术文档',
          updatedAt: _now.subtract(const Duration(days: 1, hours: 2)),
          messages: [
            ChatMessage(
              id: 'm7',
              role: ChatRole.user,
              text: '把这段 llm.cpp 的参数说明翻成中文。',
              timestamp: _now.subtract(const Duration(days: 1, hours: 3)),
            ),
            ChatMessage(
              id: 'm8',
              role: ChatRole.assistant,
              text: '已翻译完成，共 42 段。术语表沿用「量化 / 上下文窗口 / 采样」的既有译法。',
              timestamp: _now.subtract(const Duration(days: 1, hours: 2)),
            ),
          ],
        ),
        Conversation(
          id: 'c4',
          title: '离线问答：什么是 LoRA',
          updatedAt: _now.subtract(const Duration(days: 3)),
          messages: [
            ChatMessage(
              id: 'm9',
              role: ChatRole.user,
              text: '解释一下 LoRA，用我听得懂的话。',
              timestamp: _now.subtract(const Duration(days: 3)),
            ),
            ChatMessage(
              id: 'm10',
              role: ChatRole.assistant,
              text: 'LoRA 是一种只训练「小补丁」的微调方法，基座模型不动，所以手机上也能加载。',
              timestamp: _now.subtract(const Duration(days: 3)),
            ),
          ],
        ),
      ];

  // ---------------------------------------------------------------- 任务

  static List<StewardTask> tasks() => [
        StewardTask(
          id: 't1',
          title: '整理项目评审会材料',
          detail: '读取邮件附件并生成摘要',
          status: TaskStatus.running,
          progress: 0.62,
          stepsDone: 3,
          stepsTotal: 5,
        ),
        StewardTask(
          id: 't2',
          title: '设置 13:30 提前提醒',
          detail: '项目评审会 · 明天 14:00',
          status: TaskStatus.done,
          dueAt: DateTime(_now.year, _now.month, _now.day + 1, 13, 30),
        ),
        StewardTask(
          id: 't3',
          title: '生成健康周报',
          detail: '读取健康数据并生成建议',
          status: TaskStatus.scheduled,
          dueAt: DateTime(_now.year, _now.month, _now.day + 2, 9, 0),
        ),
        StewardTask(
          id: 't4',
          title: '同步垃圾短信周报',
          detail: '上一轮执行失败：判定统计库为空',
          status: TaskStatus.failed,
          dueAt: DateTime(_now.year, _now.month, _now.day, 7, 0),
        ),
      ];

  // ---------------------------------------------------------------- 技能

  static List<SkillItem> skills() => [
        SkillItem(
          id: 's1',
          name: '日程管家',
          description: '读写日历、创建提醒、冲突检测',
          icon: Icons.event_available_outlined,
          enabled: true,
          permissions: const ['日历', '提醒事项'],
          installedAt: _now.subtract(const Duration(days: 12)),
          permissionState: PermissionState.granted,
        ),
        SkillItem(
          id: 's2',
          name: '邮件摘要',
          description: '拉取邮件、附件转文本、生成结构化摘要',
          icon: Icons.mail_outline,
          enabled: true,
          permissions: const ['网络', '文件'],
          installedAt: _now.subtract(const Duration(days: 9)),
          permissionState: PermissionState.granted,
        ),
        SkillItem(
          id: 's3',
          name: '短信守卫',
          description: '垃圾短信规则库与本地 AI 判定，系统分类由过滤扩展完成',
          icon: Icons.shield_outlined,
          enabled: true,
          permissions: const ['短信过滤扩展'],
          installedAt: _now.subtract(const Duration(days: 20)),
          permissionState: PermissionState.granted,
        ),
        SkillItem(
          id: 's4',
          name: '健康周报',
          description: '读取步数、睡眠、心率与活动能量，生成每周健康建议',
          icon: Icons.monitor_heart_outlined,
          enabled: false,
          permissions: const ['健康数据（只读）'],
          permissionState: PermissionState.notRequested,
        ),
        SkillItem(
          id: 's5',
          name: '文件整理',
          description: '按规则重命名、归类下载目录文件',
          icon: Icons.folder_open_outlined,
          enabled: false,
          permissions: const ['文件'],
          permissionState: PermissionState.notRequested,
        ),
      ];

  // ---------------------------------------------------------------- 模型

  /// 模型库。
  ///
  /// 仓库 / 文件名 / 体积 / sha256 都取自 HuggingFace 上的真实文件（2026-12），
  /// 「下载」走的就是这些仓库的 resolve 直链。lm1–lm3 标成 ready 只是演示用的
  /// 种子数据，真机上并没有对应文件；接入本地推理时要改成按磁盘实际情况初始化。
  static List<LocalModel> models() => [
        LocalModel(
          id: 'lm1',
          name: 'Qwen3-1.7B-Instruct',
          quant: 'Q4_K_M',
          sizeMb: 1056,
          status: ModelStatus.ready,
          repoId: 'unsloth/Qwen3-1.7B-GGUF',
          filename: 'Qwen3-1.7B-Q4_K_M.gguf',
          sha256:
              'b139949c5bd74937ad8ed8c8cf3d9ffb1e99c866c823204dc42c0d91fa181897',
          tokensPerSec: 38.4,
          memoryMb: 1180,
          contextLength: 4096,
          description: '中文表现稳定的通用小模型，甜点区首选。',
        ),
        LocalModel(
          id: 'lm2',
          name: 'Qwen3-0.6B-Instruct',
          quant: 'Q4_K_M',
          sizeMb: 378,
          status: ModelStatus.ready,
          repoId: 'unsloth/Qwen3-0.6B-GGUF',
          filename: 'Qwen3-0.6B-Q4_K_M.gguf',
          sha256:
              'ac2d97712095a558e31573f62f466a3f9d93990898b0ec79d7c974c1780d524a',
          tokensPerSec: 71.2,
          memoryMb: 430,
          contextLength: 4096,
          description: '体积最小，适合老机型与快速任务。',
        ),
        LocalModel(
          id: 'lm3',
          name: 'Gemma-3-4B-it',
          quant: 'Q4_K_M',
          sizeMb: 2374,
          status: ModelStatus.ready,
          repoId: 'unsloth/gemma-3-4b-it-GGUF',
          filename: 'gemma-3-4b-it-Q4_K_M.gguf',
          sha256:
              '04a43a22e8d2003deda5acc262f68ec1005fa76c735a9962a8c77042a74a7d19',
          contextLength: 8192,
          description: '质量更高，需要新机型与内存授权。',
        ),
        LocalModel(
          id: 'lm4',
          name: 'Llama-3.2-3B-Instruct',
          quant: 'Q4_K_M',
          sizeMb: 1926,
          status: ModelStatus.notDownloaded,
          repoId: 'bartowski/Llama-3.2-3B-Instruct-GGUF',
          filename: 'Llama-3.2-3B-Instruct-Q4_K_M.gguf',
          sha256:
              '6c1a2b41161032677be168d354123594c0e6e67d2b9227c84f296ad037c728ff',
          contextLength: 8192,
          description: '英文与工具调用稳定，中文弱一些。',
        ),
        LocalModel(
          id: 'lm5',
          name: 'Qwen3-4B-Instruct-2507',
          quant: 'Q4_K_M',
          sizeMb: 2382,
          status: ModelStatus.notDownloaded,
          repoId: 'unsloth/Qwen3-4B-Instruct-2507-GGUF',
          filename: 'Qwen3-4B-Instruct-2507-Q4_K_M.gguf',
          sha256:
              '3605803b982cb64aead44f6c1b2ae36e3acdb41d8e46c8a94c6533bc4c67e597',
          contextLength: 8192,
          description: '更强的推理与指令跟随，代价是内存。',
        ),
      ];

  // ---------------------------------------------------------------- MCP

  static List<McpServer> mcpServers() => [
        McpServer(
          id: 'ms1',
          name: 'caldav-mcp',
          endpoint: 'https://mcp.example.com/caldav',
          connected: true,
          toolCount: 6,
        ),
        McpServer(
          id: 'ms2',
          name: 'mail-mcp',
          endpoint: 'https://mcp.example.com/mail',
          connected: true,
          toolCount: 11,
        ),
        McpServer(
          id: 'ms3',
          name: 'notes-mcp',
          endpoint: 'https://notes.example.org/mcp',
          connected: false,
          toolCount: 4,
          authMode: 'API Key',
        ),
      ];

  // ---------------------------------------------------------------- 短信

  static List<SmsRecord> smsRecords() => [
        SmsRecord(
          id: 'r1',
          sender: '10690218',
          body: '【积分提醒】您的 8600 积分将于 3 日内清零，点击 t.cn/xx 立即兑换……',
          receivedAt: _now.subtract(const Duration(minutes: 18)),
          verdict: SmsVerdict.spam,
          action: '已过滤',
          aiRuled: true,
          confidence: 0.96,
          category: '垃圾',
        ),
        SmsRecord(
          id: 'r2',
          sender: '10086',
          body: '【中国移动】您本月套餐流量已使用 80%，剩余 4.2GB。',
          receivedAt: _now.subtract(const Duration(hours: 2)),
          verdict: SmsVerdict.legit,
          action: '放行',
          category: '交易',
        ),
        SmsRecord(
          id: 'r3',
          sender: '+8613800138000',
          body: '老板在吗？我是新的供应商，有几个报价想发您邮箱，方便提供一下吗？',
          receivedAt: _now.subtract(const Duration(hours: 4)),
          verdict: SmsVerdict.spam,
          action: '已过滤',
          aiRuled: true,
          confidence: 0.88,
          category: '垃圾',
        ),
        SmsRecord(
          id: 'r4',
          sender: '95588',
          body: '【工商银行】您尾号 8821 的账户于 12月06日 转入 4,200.00 元。',
          receivedAt: _now.subtract(const Duration(hours: 6)),
          verdict: SmsVerdict.legit,
          action: '放行',
          category: '交易',
        ),
        SmsRecord(
          id: 'r5',
          sender: '10690011',
          body: '【双12】全场低至1折，关注店铺领 50 元券。',
          receivedAt: _now.subtract(const Duration(hours: 8)),
          verdict: SmsVerdict.promo,
          action: '已过滤',
          category: '推广',
        ),
      ];

  static List<BlockRule> blockRules() => const [
        BlockRule(id: 'b1', pattern: '积分..清零', kind: BlockRuleKind.regex, hits: 23),
        BlockRule(id: 'b2', pattern: '1069 开头的营销号段', kind: BlockRuleKind.sender, hits: 118),
        BlockRule(id: 'b3', pattern: '退订回 T', kind: BlockRuleKind.keyword, hits: 64),
        BlockRule(id: 'b4', pattern: '提供一下.*邮箱', kind: BlockRuleKind.regex, hits: 9),
      ];
}

String formatTime(DateTime t) {
  final h = t.hour.toString().padLeft(2, '0');
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

String formatDue(DateTime? t) {
  if (t == null) return '';
  final now = DateTime.now();
  final d = DateTime(t.year, t.month, t.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = d.difference(today).inDays;
  final prefix = diff == 0 ? '今天' : (diff == 1 ? '明天' : '${t.month}月${t.day}日');
  return '$prefix ${formatTime(t)}';
}

String formatRelative(DateTime t) {
  final now = DateTime.now();
  final diff = now.difference(t);
  if (diff.inMinutes < 1) return '刚刚';
  if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前';
  if (diff.inHours < 24) return '${diff.inHours} 小时前';
  if (diff.inDays < 7) return '${diff.inDays} 天前';
  return '${t.month}月${t.day}日';
}

String formatSize(int mb) {
  if (mb >= 1024) return '${(mb / 1024).toStringAsFixed(2)} GB';
  return '$mb MB';
}
