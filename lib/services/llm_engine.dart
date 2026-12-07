import 'dart:io';

import 'package:extensions/ai.dart' as ai;
import 'package:flutter/foundation.dart';
import 'package:llama_cpp_flutter/llama_cpp_flutter.dart';

/// 没有可用模型 / 当前平台不支持推理时抛出，消息直接给用户看。
class LlmUnavailable implements Exception {
  const LlmUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 一条送进模型的对话。
class LlmMessage {
  const LlmMessage(this.role, this.text);

  /// `user` 或 `assistant`。
  final String role;
  final String text;
}

/// 一次生成请求。
class LlmRequest {
  const LlmRequest({
    required this.modelId,
    required this.modelName,
    required this.modelPath,
    required this.messages,
    this.systemPrompt = '',
    this.contextSize = 4096,
    this.maxTokens = 512,
    this.temperature = 0.7,
  });

  final String modelId;
  final String modelName;

  /// GGUF 文件的绝对路径（沙盒里那个）。
  final String modelPath;

  /// 历史消息，最后一条是本次用户输入。
  final List<LlmMessage> messages;

  final String systemPrompt;
  final int contextSize;
  final int maxTokens;
  final double temperature;
}

/// 本地推理引擎。
///
/// 抽成接口是为了：① 测试里注入假引擎，不碰真模型；② 平台不支持时
/// （web / Windows 调试）能退化成一个可读的错误，而不是崩掉。
abstract class LlmEngine {
  /// 已经加载的模型文件路径，没加载为 null。
  String? get loadedPath;

  /// 生成文本片段。取消请调 [cancel]。
  Stream<String> generate(LlmRequest request);

  Future<void> cancel();

  Future<void> dispose();
}

/// llama.cpp 实现（iOS / macOS 原生，Metal）。
class LlamaCppEngine implements LlmEngine {
  LlamaCppEngine({this.runtimeFactory});

  /// 测试可以注入假的 runtime；默认走插件提供的原生实现。
  final LlamaRuntime Function()? runtimeFactory;

  LlamaRuntime? _runtime;
  LlamaSession? _session;
  ChatFormat? _format;
  String? _loadedPath;

  @override
  String? get loadedPath => _loadedPath;

  @override
  Stream<String> generate(LlmRequest request) async* {
    final session = await _sessionFor(request);
    final format = _format;
    if (format == null) {
      throw const LlmUnavailable('无法识别这个模型的对话格式');
    }

    final messages = <ai.ChatMessage>[
      if (request.systemPrompt.trim().isNotEmpty)
        ai.ChatMessage.fromText(ai.ChatRole.system, request.systemPrompt),
      for (final m in request.messages)
        ai.ChatMessage.fromText(
          m.role == 'assistant' ? ai.ChatRole.assistant : ai.ChatRole.user,
          m.text,
        ),
    ];
    final rendered = format.render(
      messages,
      tools: const <ai.AIFunctionDeclaration>[],
      enableThinking: false,
    );

    yield* session.generate(
      rendered.text,
      maxTokens: request.maxTokens,
      temperature: request.temperature,
      stopSequences: rendered.stopSequences,
    );
  }

  @override
  Future<void> cancel() async {
    await _session?.cancel();
  }

  Future<LlamaSession> _sessionFor(LlmRequest request) async {
    final existing = _session;
    if (existing != null && _loadedPath == request.modelPath) return existing;
    await _releaseSession();

    final file = File(request.modelPath);
    if (!await file.exists()) {
      throw const LlmUnavailable(
        '找不到模型文件，去「设置 → 模型管理」重新下载一个模型。',
      );
    }

    final runtime = _runtime ??= _createRuntime();
    final format = resolveChatFormat(
      detectChatFormatNameForGguf(await _readHeader(file)),
    );
    if (format == null) {
      throw const LlmUnavailable('无法识别这个模型的对话格式');
    }

    final session = await runtime.loadModel(
      ModelSpec(
        id: request.modelId,
        displayName: request.modelName,
        modelUrl: Uri.file(request.modelPath),
        contextSize: request.contextSize,
        format: format,
        sampling: SamplingDefaults(
          maxTokens: request.maxTokens,
          temperature: request.temperature,
        ),
      ),
      localPath: request.modelPath,
    );

    _session = session;
    _format = format;
    _loadedPath = request.modelPath;
    return session;
  }

  /// 读 GGUF 头部，用来判断该用哪套对话模板（ChatML / Llama3 / Gemma…）。
  Future<Uint8List> _readHeader(File file) async {
    final raf = await file.open();
    try {
      final length = await raf.length();
      final size = length < 128 * 1024 ? length : 128 * 1024;
      return await raf.read(size);
    } finally {
      await raf.close();
    }
  }

  LlamaRuntime _createRuntime() {
    try {
      return runtimeFactory?.call() ?? createLlamaRuntime();
    } on UnsupportedError {
      throw const LlmUnavailable('当前平台不支持本地推理（需要 iOS 或 macOS 真机）。');
    }
  }

  Future<void> _releaseSession() async {
    final session = _session;
    _session = null;
    _loadedPath = null;
    _format = null;
    if (session != null) {
      try {
        await session.dispose();
      } catch (e) {
        debugPrint('dispose llama session failed: $e');
      }
    }
  }

  @override
  Future<void> dispose() async {
    await _releaseSession();
    _runtime = null;
  }
}
