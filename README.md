# steward

Steward —— 本地大模型管家：执行、提醒与短信过滤（Flutter，iOS 26 Liquid Glass）。

## 运行与验证

```bash
flutter pub get
flutter analyze
flutter test                  # 布局 / 二级页 / 文本样式的回归测试
flutter build ios --release   # 真机构建，见 IOS_BUILD.md
```

`tool/preview/main.dart` 是**只用于调试、不参与打包**的预览入口：把单个页面
单独渲染出来，方便没有真机时核对布局。

```bash
flutter build web -t tool/preview/main.dart --release -o build/preview
# 打开 ?mode=tab:0..4
#      ?mode=push:rules|records|models|mcp|convs|health
#      ?mode=nomaterial   （复现「文本下面两条黄线」）
#      &theme=minimal     （关掉玻璃着色器）
```

## 功能进度

- [x] **模型下载（真实）**：`lib/services/model_downloader.dart` 走 HTTP(S)，
  先写 `<目标>.part`，用 `Range` 断点续传，`Content-Range` 拿总大小，完成后按
  HuggingFace 的 LFS sha256 校验，再原子改名；暂停保留 `.part`，取消删残片。
  文件落在 `lib/services/model_storage.dart` 指向的沙盒目录
  （iOS 为 `$HOME/Documents/Models`）。模型元数据里的仓库 / 文件名 / 体积 /
  sha256 都是 HF 上的真实文件。
- [x] **本地推理（llama.cpp）**：`lib/services/llm_engine.dart` 用
  `llama_cpp_flutter` 的 iOS/macOS 原生 xcframework（Metal）。加载时读 GGUF 头
  识别对话模板（Qwen / Llama3 / Gemma / ChatML），按模板渲染 prompt 与 stop
  序列；对话页流式追加 token，可中途停止；没有可用模型或推理失败都会给出可读
  提示。iOS 部署目标因此提到 **16.4**，并通过 `ios/Podfile` 走 CocoaPods
  （其余插件仍是 SPM）。
- [ ] MCP 客户端（Streamable HTTP）
- [ ] 短信过滤扩展（iOS 原生 Extension）

## 几条容易踩的约定

- **数据层必须建在 `MaterialApp` 之上**（`main.dart` 里的 `_StewardAppState`）。
  `AppState` 是 InheritedWidget；如果建在 `AppShell` 里，`Navigator.push`
  出来的二级页不在它的子树里，`context.models` / `context.sms` 会抛异常，
  release 下整页变成灰色（ErrorWidget）。
- **`GlassScaffold(extendBody: true)` 不会给顶栏留位置**：body 是
  `Positioned.fill`，页面要自己在滚动视图的 padding 里加上「状态栏 + 顶栏高度」。
  body 不是滚动视图时（Column / 表单 / 聊天页）应改用 `extendBody: false`，
  让 scaffold 把 body 摆在顶栏下沿。
- **`Text` 必须在 `Material` 之下**。否则会继承 `MaterialApp` 的兜底样式
  `_errorTextStyle`（红字 + 黄色双下划线），看起来就是「文字底部两条黄线」。
  `TabShell`（`GlassScaffold`）不是 Material，所以根节点补了一层透明 `Material`。
- 五个 Tab 页各有一条 `CupertinoNavigationBar`，Hero 用的是同一个默认 tag，
  而 `IndexedStack` 会把五个页面同时挂在同一棵子树里；只让当前 Tab 参与 Hero，
  否则 push 二级页时会报 "multiple heroes share the same tag"。
