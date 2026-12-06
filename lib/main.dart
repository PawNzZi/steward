import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'app_shell.dart';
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

  // 上架前必须打开：Flutter Debug 模式下，所有文本会画出黄色双横线基准线
  // （baseline debug paint），所有 Material 组件会带红框（debug banners）。
  debugPaintBaselinesEnabled = false;
  debugPaintSizeEnabled = false;
  debugRepaintRainbowEnabled = false;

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

class StewardApp extends StatelessWidget {
  const StewardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Steward',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      home: const AppShell(),
    );
  }
}
