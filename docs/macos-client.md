# mystabx macOS 客户端

| 项 | 内容 |
|---|---|
| 文档版本 | v0.6.0 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | 登录/主页均无栏；**登录后空白画布**（无菜单 / 顶栏 / 占位文案）；Fincept 顶栏改造暂停；主题切换 + 透明字标；本地鉴权；AppIcon；Bridge/C++ 仅预留 |
| 配套 | [产品设计](./product-design.md) · [架构设计](./architecture.md) · [客户端鉴权](./auth-client.md) · [仓库说明](../README.md) |

---

## 1. 定位

- **原生 Mac 客户端**：产品方向仍是 Swift + **AppKit** 为主；当前工程来自 Xcode 新建模板，壳层暂为 **SwiftUI + Core Data**，业务 UI / AppKit 迁移后续再做。
- **UIKit / Catalyst**：仅在仓库根 `SharedOptional/` 预留，**不是** iOS 工程，未加入编译 target。
- **C++ 桥接预留**：`MystabxBridge/`（ObjC++）与 `CppCore/`（C ABI）已在磁盘与 Xcode Groups 中占位，**尚未**编入 target；C++ 业务树清空后待重建。
- **文档与品牌**：根目录 `docs/`、`brand/` 不进入任何编译 target。

---

## 2. 目录（仓库根 = Xcode 工程根）

```text
mystabx/                         # 仓库根
├── mystabx.xcodeproj/           # 在此打开（Xcode 27+ JSON project.xcproj）
├── Mystabx/                     # App target 源码（folder reference）
│   ├── App/                     # Swift 入口、Auth、Shell、Login / Root 视图
│   └── Resources/               # Assets.xcassets（AppIcon、Wordmark）、xcdatamodeld
├── MystabxBridge/               # ObjC++ 薄桥预留（无 target membership）
├── CppCore/                     # C ABI / C++ 接入预留（无 target membership）
├── SharedOptional/              # UIKit/Catalyst 预留（无 target membership）
├── mystabxTests/                # 单元测试 target
├── mystabxUITests/              # UI 测试 target
├── docs/                        # 设计文档（不进 App）
├── brand/                       # 品牌资源（不进 App）
└── LICENSE
```

Xcode Groups 与上表磁盘目录对齐；不要把 `docs/`、`brand/` 或整个未来 C++ 树塞进 App target。

---

## 3. 用 Xcode 打开 / 构建

```bash
open /Users/x/Documents/mystabx/mystabx.xcodeproj
```

命令行（`DerivedData/` 已 gitignore）：

```bash
cd /Users/x/Documents/mystabx
xcodebuild -scheme mystabx -configuration Debug -derivedDataPath DerivedData build
```

产物：`DerivedData/Build/Products/Debug/mystabx.app`。

Targets：`mystabx`（App）· `mystabxTests` · `mystabxUITests`。Scheme：`mystabx`。

`ASSETCATALOG_COMPILER_APPICON_NAME=AppIcon`；图标源稿见根目录 `brand/mystabx-icon-app.jpg`（全出血派生 `brand/mystabx-icon-app-fullbleed.png`）。

---

## 4. 桥接规划（尚未落地）

```text
Swift
  → MystabxBridge（ObjC++，待实现）
  → CppCore C ABI（待实现）
  → 未来 C++ 核心模块（engine / runtime / gateway 等）
```

接入时：源文件放入对应目录，再在 `project.xcproj` 为相关 target 增加 membership；勿让 Swift 直接 `#include` C++。

---

## 5. 登录与鉴权（本阶段）

- 冷启动：`RootView` → 未登录显示 `LoginView`；成功后进入空白 `ContentView`（仅保留最小路由状态，界面无菜单 / 顶栏 / 文案 / 控件）。
- 默认后端：`LocalAuthService`（HMAC-SHA256 校验种子用户 `owner`）。
- 远程：`RemoteAuthClientStub` + `AuthService` 协议预留；细节见 [auth-client.md](./auth-client.md)。
- UI 气质对照历史 Vue：`ui/src/views/auth/LoginView.vue` @ `2f2506c`。
- **无标题栏**：登录与登录后主页一致——`WindowGroup.windowStyle(.hiddenTitleBar)` + `LoginWindowChrome`（`titlebarAppearsTransparent` / `fullSizeContentView` / 隐藏 title）；红绿灯可点，窗口可拖拽。
- **透明字标**：Assets `WordmarkLight` / `WordmarkDark` 用 `brand/mystabx-wordmark-*.png`（透明底）；登录表单大标同源。
- **主题切换**：登录页右上角按钮；`AppThemeController` 偏好键 `mystabx_theme`（默认 `dark`）。主壳暂无主题控件（空白画布）。

---

## 6. 登录后主壳（现状）

- **空白画布**：`ContentView` 无可见 UI；`Mystabx/App/Shell/` 已移除。
- **暂停**：Fincept 风格顶栏模块改造、侧栏主导航、占位页与工作台 Dashboard 均不继续落地，待另行重启。
- 产品能力映射仍见 [product-design.md](./product-design.md) §5.3（规划口径；当前代码未实现菜单树）。

---

## 7. 已知限制

- 登录后主区为空白壳，尚无盯盘 / 下单 / 策略业务 UI。
- 远程鉴权未实现网络调用；会话元数据暂存 UserDefaults（口令永不落盘）。
- 未接入任何 C++ 模块；Bridge / CppCore 仅为预留。
- App Sandbox / Hardened Runtime 按模板开启；签名 Automatic。
- `DerivedData/` 为本地产物，勿提交。

---

## 8. 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.6.0 | 2026-12-07 | 登录后清空为空白画布；移除 Shell；暂停 Fincept 顶栏改造 |
| v0.5.0 | 2026-12-07 | （未合入主线意图）顶栏 Fincept / 工作台占位草案，已撤回 |
| v0.4.0 | 2026-12-07 | 主壳侧栏菜单 + 占位页（对照 product-design §5.3）；保留无栏 / 主题 / 本地登录 |
| v0.3.2 | 2026-12-07 | 登录后主页清空占位 UI；主页与登录同无栏 |
| v0.3.1 | 2026-12-07 | 登录无栏、透明字标、深浅色切换与布局权重；见 auth-client.md |
| v0.3.0 | 2026-12-07 | 登录页（对照历史 Vue）+ 本地 HMAC 鉴权 + 远程 stub；见 auth-client.md |
| v0.2.1 | 2026-12-07 | 接入 macOS `AppIcon.appiconset`（由 `brand/` 蓝底白 M 全出血派生） |
| v0.2.0 | 2026-12-07 | 整理用户新建工程：上移仓库根、`Mystabx/{App,Resources}`、Bridge/CppCore 预留；`mystabx.xcodeproj` |
| v0.1.1 | 2026-12-07 | （历史）旧 AppKit 工程上移仓库根；随后代码树曾清空 |
| v0.1.0 | 2026-12-07 | （历史）首版 AppKit 壳、ObjC++ 桥、catalog 冒烟 |
