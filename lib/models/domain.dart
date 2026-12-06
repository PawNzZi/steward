import 'package:flutter/material.dart';

/// 领域模型。接入真实 runtime（llama.cpp / mcp_dart / HealthKit / ILMessageFilter）后替换数据源。

enum ToolCallStatus { pending, running, success, failed }

class ToolCall {
  const ToolCall({
    required this.name,
    required this.summary,
    required this.status,
    this.durationMs,
    this.output,
    this.server,
  });

  final String name;
  final String summary;
  final ToolCallStatus status;
  final int? durationMs;
  final String? output;
  final String? server;
}

enum ChatRole { user, assistant }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.timestamp,
    this.steps = const [],
    this.toolCalls = const [],
  });

  final String id;
  final ChatRole role;
  final String text;
  final DateTime timestamp;
  final List<String> steps;
  final List<ToolCall> toolCalls;
}

/// 会话（可新建 / 保存 / 删除）。
class Conversation {
  const Conversation({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.messages,
    this.pinned = false,
  });

  final String id;
  final String title;
  final DateTime updatedAt;
  final List<ChatMessage> messages;
  final bool pinned;

  int get messageCount => messages.length;

  String get preview {
    if (messages.isEmpty) return '还没有消息';
    return messages.first.text;
  }
}

enum TaskStatus { running, done, scheduled, failed }

class StewardTask {
  const StewardTask({
    required this.id,
    required this.title,
    required this.detail,
    required this.status,
    this.dueAt,
    this.progress,
    this.stepsDone,
    this.stepsTotal,
  });

  final String id;
  final String title;
  final String detail;
  final TaskStatus status;
  final DateTime? dueAt;
  final double? progress;
  final int? stepsDone;
  final int? stepsTotal;
}

/// 权限申请状态。
enum PermissionState { notRequested, granted, denied }

class SkillItem {
  const SkillItem({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.enabled,
    required this.permissions,
    this.installedAt,
    this.permissionState = PermissionState.notRequested,
    this.permissionDetail,
  });

  final String id;
  final String name;
  final String description;
  final IconData icon;
  final bool enabled;
  final List<String> permissions;
  final DateTime? installedAt;
  final PermissionState permissionState;
  final String? permissionDetail;

  SkillItem copyWith({
    bool? enabled,
    PermissionState? permissionState,
    String? permissionDetail,
  }) =>
      SkillItem(
        id: id,
        name: name,
        description: description,
        icon: icon,
        enabled: enabled ?? this.enabled,
        permissions: permissions,
        installedAt: installedAt,
        permissionState: permissionState ?? this.permissionState,
        permissionDetail: permissionDetail ?? this.permissionDetail,
      );
}

enum ModelStatus { notDownloaded, downloading, paused, ready, error }

class LocalModel {
  const LocalModel({
    required this.id,
    required this.name,
    required this.quant,
    required this.sizeMb,
    required this.status,
    required this.repoId,
    required this.filename,
    this.progress = 0,
    this.tokensPerSec,
    this.memoryMb,
    this.description = '',
    this.contextLength,
    this.sha256,
    this.errorMessage = '',
  });

  final String id;
  final String name;
  final String quant;
  final int sizeMb;
  final ModelStatus status;
  final String repoId;
  final String filename;
  final double progress;
  final double? tokensPerSec;
  final int? memoryMb;
  final String description;
  final int? contextLength;

  /// HuggingFace 上记录的 LFS sha256，下载完成后据此校验；为空则跳过校验。
  final String? sha256;

  /// 下载失败时的原因（[ModelStatus.error] 时显示）。
  final String errorMessage;

  String get hfUrl => 'https://huggingface.co/$repoId';

  /// 真正下载用的直链（HF 会 302 到 CDN）。
  String get downloadUrl =>
      'https://huggingface.co/$repoId/resolve/main/$filename';

  LocalModel copyWith({
    ModelStatus? status,
    double? progress,
    int? sizeMb,
    String? errorMessage,
  }) =>
      LocalModel(
        id: id,
        name: name,
        quant: quant,
        sizeMb: sizeMb ?? this.sizeMb,
        status: status ?? this.status,
        repoId: repoId,
        filename: filename,
        progress: progress ?? this.progress,
        tokensPerSec: tokensPerSec,
        memoryMb: memoryMb,
        description: description,
        contextLength: contextLength,
        sha256: sha256,
        errorMessage: errorMessage ?? this.errorMessage,
      );
}

class McpServer {
  const McpServer({
    required this.id,
    required this.name,
    required this.endpoint,
    required this.connected,
    required this.toolCount,
    this.authMode = 'OAuth 2.0',
  });

  final String id;
  final String name;
  final String endpoint;
  final bool connected;
  final int toolCount;
  final String authMode;
}

enum SmsVerdict { spam, legit, promo }

/// 拦截记录。
///
/// 注意：iOS 过滤扩展只能拿到「发件人 + 正文」并在本地判定，
/// 无法在系统短信 App 之外长期保存会话记录，因此这里的记录
/// 来自本地统计库（仅存判定结果与脱敏摘要）。
class SmsRecord {
  const SmsRecord({
    required this.id,
    required this.sender,
    required this.body,
    required this.receivedAt,
    required this.verdict,
    required this.action,
    this.aiRuled = false,
    this.confidence,
    this.category,
  });

  final String id;
  final String sender;
  final String body;
  final DateTime receivedAt;
  final SmsVerdict verdict;
  final String action;
  final bool aiRuled;
  final double? confidence;

  /// 系统短信分类结果（交易 / 推广 / 垃圾）。
  final String? category;
}

class BlockRule {
  const BlockRule({
    required this.id,
    required this.pattern,
    required this.kind,
    required this.hits,
  });

  final String id;
  final String pattern;
  final BlockRuleKind kind;
  final int hits;
}

enum BlockRuleKind { keyword, regex, sender }

/// 运行状态（模型 + 资源占用）。
class RuntimeStatus {
  const RuntimeStatus({
    required this.modelName,
    required this.quant,
    required this.tokensPerSec,
    required this.memoryMb,
    required this.memoryLimitMb,
    required this.thermal,
    required this.contextTokens,
    required this.contextLimit,
  });

  final String modelName;
  final String quant;
  final double tokensPerSec;
  final int memoryMb;
  final int memoryLimitMb;
  final String thermal;
  final int contextTokens;
  final int contextLimit;

  double get memoryRatio => (memoryMb / memoryLimitMb).clamp(0.0, 1.0);
  double get contextRatio => (contextTokens / contextLimit).clamp(0.0, 1.0);
}

/// 健康数据摘要（HealthKit）。
class HealthSummary {
  const HealthSummary({
    required this.steps,
    required this.stepsGoal,
    required this.sleepHours,
    required this.restingHeartRate,
    required this.activeEnergyKcal,
    required this.updatedAt,
  });

  final int steps;
  final int stepsGoal;
  final double sleepHours;
  final int restingHeartRate;
  final int activeEnergyKcal;
  final DateTime updatedAt;
}
