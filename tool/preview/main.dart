// 开发用预览入口（不参与正式打包）：
//
//   flutter build web -t tool/preview/main.dart --release -o build/preview
//
// 之后用浏览器打开 `?mode=<名字>` 单独预览某个页面，在没有 iOS 真机时用来
// 核对布局、复现二级页问题。
//
// mode 取值：
//   home / tab:0..4   完整的 App（与 main.dart 相同的根结构）
//                     0 对话 1 任务 2 技能 3 拦截 4 设置
//   push:<页面>       从 App 出发，按真实代码路径 push 二级页
//                     rules / records / models / mcp / convs / health
//   nomaterial        没有 Material 祖先的 Text（复现黄色双下划线）
//   withmaterial      同一段文字，外面补一层透明 Material（对照）
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:steward/main.dart';
import 'package:steward/pages/detail/conversation_list_page.dart';
import 'package:steward/pages/detail/health_report_page.dart';
import 'package:steward/pages/detail/mcp_servers_page.dart';
import 'package:steward/pages/detail/model_manager_page.dart';
import 'package:steward/pages/detail/sms_records_page.dart';
import 'package:steward/pages/detail/sms_rules_page.dart';
import 'package:steward/theme/app_theme.dart';

final _navigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final mode = Uri.base.queryParameters['mode'] ?? 'home';
  runApp(_PreviewApp(mode: mode));
}

class _PreviewApp extends StatefulWidget {
  const _PreviewApp({required this.mode});

  final String mode;

  @override
  State<_PreviewApp> createState() => _PreviewAppState();
}

class _PreviewAppState extends State<_PreviewApp> {
  @override
  void initState() {
    super.initState();
    if (widget.mode.startsWith('push:')) {
      final page = _detailPage(widget.mode.substring('push:'.length));
      // 等首帧 + 一次路由动画之后再把二级页推上去，模拟用户点开二级页的路径
      // （push 的是根 Navigator，和 App 里 Navigator.of(context) 完全一致）。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future<void>.delayed(const Duration(milliseconds: 600), () {
          final nav = _navigatorKey.currentState;
          if (nav == null || page == null) return;
          nav.push(MaterialPageRoute<void>(builder: (_) => page));
        });
      });
    }
  }

  Widget? _detailPage(String name) => switch (name) {
        'rules' => const SmsRulesPage(),
        'records' => const SmsRecordsPage(),
        'models' => const ModelManagerPage(),
        'mcp' => const McpServersPage(),
        'convs' => const ConversationListPage(),
        'health' => const HealthReportPage(),
        _ => null,
      };

  int get _tab {
    if (!widget.mode.startsWith('tab:')) return 0;
    return int.tryParse(widget.mode.substring(4)) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.mode == 'nomaterial' || widget.mode == 'withmaterial') {
      return LiquidGlassWidgets.wrap(
        adaptiveQuality: false,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark(),
          home: widget.mode == 'withmaterial'
              ? const Material(
                  type: MaterialType.transparency,
                  child: _NoMaterialProbe(),
                )
              : const _NoMaterialProbe(),
        ),
      );
    }

    return LiquidGlassWidgets.wrap(
      adaptiveQuality: false,
      respectSystemAccessibility: true,
      brightnessResolver: Theme.maybeBrightnessOf,
      // ?theme=minimal 关掉玻璃着色器，用来区分「布局问题」和「web 上玻璃
      // 降级渲染的伪影」。
      theme: Uri.base.queryParameters['theme'] == 'minimal'
          ? const GlassThemeData.minimal()
          : null,
      child: StewardApp(initialTab: _tab, navigatorKey: _navigatorKey),
    );
  }
}

/// 故意不放 Material：MaterialApp 会用 `_errorTextStyle`（红字 + 黄色双下划线）
/// 兜底，用来演示「文本下面的双黄线」到底从哪来。
class _NoMaterialProbe extends StatelessWidget {
  const _NoMaterialProbe();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 15, height: 1.6, color: Colors.white);
    return const ColoredBox(
      color: AppColors.bg,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('这行文字没有 Material 祖先', style: style),
            SizedBox(height: 12),
            Text('会出现两条黄色下划线（装饰来自兜底样式）', style: style),
          ],
        ),
      ),
    );
  }
}
