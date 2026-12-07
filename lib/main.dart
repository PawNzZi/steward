import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'app_shell.dart';
import 'data/mock_data.dart';
import 'services/llm_engine.dart';
import 'services/model_downloader.dart';
import 'services/model_storage.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  // 注意：只 wrap，不 initialize()。
  // initialize() 会预编译玻璃着色器并在运行时逐帧执行，和本地模型抢 GPU。
  // 我们要的是 iOS 26 原生 UIKit 玻璃，由系统合成器负责，不走 Flutter 着色器。
  runApp(
    LiquidGlassWidgets.wrap(
      adaptiveQuality: true,
      respectSystemAccessibility: true,
      brightnessResolver: Theme.maybeBrightnessOf,
      child: const StewardApp(),
    ),
  );
}

class StewardApp extends StatefulWidget {
  const StewardApp({
    super.key,
    this.initialTab = 0,
    this.navigatorKey,
    this.modelDownloader,
    this.modelStorage,
    this.modelStore,
    this.llmEngine,
  });

  /// 启动时选中的 Tab（深链 / 预览 / 测试用）。
  final int initialTab;

  /// 根 Navigator 的 key，供深链、预览和测试定位路由。
  final GlobalKey<NavigatorState>? navigatorKey;

  /// 测试注入：默认用真实 HTTP 下载器。
  final ModelDownloader? modelDownloader;

  /// 测试注入：默认用 App 沙盒里的模型目录。
  final ModelFileStore? modelStorage;

  /// 测试注入：整块替换模型 store（优先级高于 downloader / storage）。
  final ModelStore? modelStore;

  /// 测试注入：默认用 llama.cpp 真引擎。
  final LlmEngine? llmEngine;

  @override
  State<StewardApp> createState() => _StewardAppState();
}

class _StewardAppState extends State<StewardApp> {
  // 数据层必须在 MaterialApp **之上**创建。
  //
  // AppState 是 InheritedWidget，只能被它的子树读到；如果把它建在
  // MaterialApp.home（AppShell）里面，那么所有用 Navigator.push 打开的
  // 二级页都挂在根 Navigator 下、并不在 AppState 的子树里，页面里
  // `context.models` / `context.sms` 一取就是 null → 抛异常 → 二级页整屏
  // 变成 ErrorWidget（release 下就是一块灰色）。
  late final ConversationStore _conversations =
      ConversationStore(MockData.conversations());
  late final ModelStore _models = widget.modelStore ??
      ModelStore(
        MockData.models(),
        downloader: widget.modelDownloader,
        storage: widget.modelStorage,
      );
  late final SkillStore _skills = SkillStore(MockData.skills());
  late final SmsStore _sms = SmsStore(
    rules: MockData.blockRules(),
    records: MockData.smsRecords(),
  );
  late final LlmEngine _llm = widget.llmEngine ?? LlamaCppEngine();

  @override
  Widget build(BuildContext context) {
    return AppState(
      conversations: _conversations,
      models: _models,
      skills: _skills,
      sms: _sms,
      llm: _llm,
      child: MaterialApp(
        title: 'Steward',
        debugShowCheckedModeBanner: false,
        navigatorKey: widget.navigatorKey,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        // MaterialApp 给「没有 Material 祖先的文本」准备的兜底样式是
        // 红字 + 黄色双下划线（material/app.dart 里的 _errorTextStyle），
        // 用来提醒开发者把 Text 放进 Material。GlassScaffold 不是 Material，
        // 于是对话气泡、步骤列表、标签栏文字都继承到了那条黄色双下划线。
        // 在 Navigator 之上补一层透明 Material，整棵树都有正确的默认文本样式。
        builder: (context, child) =>
            Material(type: MaterialType.transparency, child: child!),
        home: AppShell(initialIndex: widget.initialTab),
      ),
    );
  }

  @override
  void dispose() {
    _llm.dispose();
    super.dispose();
  }
}
