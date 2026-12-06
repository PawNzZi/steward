# Steward — iOS 真机构建说明（Windows + ios-builder 远程打包）

本工程由 Flutter 创建，目标平台 iOS。以下是在**没有 Mac** 的情况下
产出 `.ipa` 并装到真机的说明。

---

## 1. 关键结论先说

**在 Windows 本机上无法直接 `flutter build ipa`。**

Apple 的构建链（Xcode / clang / codesign）只在 macOS 上存在，
Windows 上的 `flutter build ipa` 会直接报错退出。
所以必须走**远程 Mac 构建**，也就是你在用的 ios-builder。

---

## 2. 工程当前的 iOS 配置

| 项 | 值 | 说明 |
|---|---|---|
| Bundle ID | `com.steward.steward` | 可在 `ios/Runner.xcodeproj` 里改 |
| 最低 iOS 版本 | **15.0** | Liquid Glass 需要 26.0+，低版本自动降级 |
| Podfile | **不存在** | 含原生插件后第一次远程构建会自动生成 |
| Swift Package Manager | Flutter 3.19+ 默认启用 | `native_liquid_glass` / `liquid_glass_widgets` 都支持 SPM |

> **重要**：`liquid_glass_widgets` 是**纯 Dart 包**，没有原生代码，
> 所以它不会出现在 Podfile 里，也不需要 CocoaPods 配置。
> iOS 26 上玻璃由系统 UIKit 渲染（`UIVisualEffectView` / `NSGlassEffectView` 系列），
> 不经过 Flutter 的绘制管线。

---

## 3. 用 ios-builder 打包

### 3.1 需要先把代码推到一个 git 仓库

远程构建机拉代码下来编译，所以必须有可访问的仓库地址。

```bash
cd steward
git init
git add .
git commit -m "Steward: iOS 26 native liquid glass UI"
git remote add origin <你的仓库地址>
git push -u origin main
```

### 3.2 在 ios-builder 里创建构建任务

需要提供的信息（按 ios-builder 面板实际字段填）：

| 字段 | 值 |
|---|---|
| 仓库地址 | 你的 git remote |
| 分支 | `main` |
| Flutter 版本 | `3.47.9` 或更高（`liquid_glass_widgets` 要求 ≥ 3.41.0） |
| 构建命令 | `flutter build ipa --release --export-method development` |
| 产物路径 | `build/ios/ipa/*.ipa` |
| 签名方式 | 见下方 3.3 |

### 3.3 签名（这是最容易卡住的一步）

`.ipa` 必须被签名才能装进 iPhone。三种路径，按易用程度排序：

**A. 用你的 Apple 开发者账号 + 远程机型列表（推荐）**

1. 在 [developer.apple.com](https://developer.apple.com) 登记你要装的 iPhone 的 **UDID**
2. 生成 **Development Provisioning Profile**，包含该 UDID
3. 导出 **Development 证书**（`.p12` + 密码）
4. 在 ios-builder 里上传：证书 p12、profile、team id
5. 构建命令用 `--export-method development`

**B. 用 Ad Hoc（内部分发，不用开发者账号的 TestFlight）**

同上，但 profile 改成 **Ad Hoc**，导出方式改成 `--export-method ad-hoc`。
设备上限 100 台/年，适合自己和小团队用。

**C. 用 App Store Connect + TestFlight**

导出方式 `--export-method app-store`，上传到 ASC，再通过 TestFlight 安装。
最省心但审核/上传链路最长，不适合快速迭代。

> 你只是自己真机预览，**用 A 最快**。

### 3.4 装到手机

拿到 `.ipa` 后三种方式装：

- **Apple Configurator 2**（需要在 Mac 上；没有 Mac 就用下面两个）
- **Self Service / 蒲公英 / 分发链接**：把 ipa 传到内部分发平台，手机 Safari 打开安装
- **Xcode Devices**（有 Mac 的话最直接）

Windows 上没有 Mac 时，推荐 **蒲公英 / fir.im 这类内部分发平台**，
把 `.ipa` 上传后生成一个安装链接，iPhone 上点开即可（需要先在手机上信任开发者证书：
设置 → 通用 → VPN 与设备管理）。

---

## 4. 在 iPhone 上运行的前置条件

1. **iOS 26.0+**：只有这样才看得到真正的液态玻璃。
   iOS 15–25 会降级成系统标准导航栏/标签栏外观（功能完全正常，只是没有玻璃）。
2. **首次打开会提示「未受信任的开发者」**：
   设置 → 通用 → VPN 与设备管理 → 点击你的开发者证书 → 信任。
3. **开发签名有效期 7 天**（免费账号）或 **1 年**（付费开发者账号）。
   免费账号每 7 天要重新签名打包，付费账号不用。

---

## 5. 性能说明（为什么这一版不会卡）

你担心的「渲染玻璃和本地模型抢 GPU」是真实问题，这一版的规避方式：

| 做法 | 效果 |
|---|---|
| 用 `liquid_glass_widgets` 但**不调用 `initialize()`** | 不预编译玻璃着色器 |
| 玻璃只放**标签栏 + 导航栏 + 悬浮控件** | 每屏 1–2 个玻璃元素 |
| 列表内容全部用**不透明卡片** | 无额外合成开销 |
| 页面切换用 `IndexedStack`（不重复构建） | 无重建成本 |
| iOS 26 上玻璃由 UIKit 合成 | 走系统合成器，不进 Flutter 的绘制管线 |

**后续接入本地模型时**：模型推理（llama.cpp / Metal）和 UIKit 合成器是两条独立管线，
不会互相抢占。真正会抢 GPU 的是**Flutter 自绘的动画和模糊**，
这一版已经全部移除。

---

## 6. 下一步：短信过滤扩展

短信过滤需要额外一个 target（`ILMessageFilterExtension`），
它涉及 App Group 和独立签名，等你确认主工程能在真机跑起来之后再单独做。

届时需要在 `ios/` 下新增：

```
ios/StewardMessageFilter/
├── Info.plist
├── StewardMessageFilter.swift
└── NSExtension → com.apple.identitylookup.message-filter
```

并配置 App Group `group.com.steward.steward` 用于主 App 与扩展共享规则库。

---

## 7. 快速自检

远程构建失败时，先看这几项：

```bash
# 1. 依赖能解析
flutter pub get

# 2. 静态检查干净
flutter analyze

# 3. 单元测试通过
flutter test
```

本机已确认：

```
flutter analyze  → No issues found!
flutter test     → All tests passed! (2)
```
