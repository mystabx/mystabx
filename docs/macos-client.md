# mystabx macOS 客户端

| 项 | 内容 |
|---|---|
| 文档版本 | v0.4.0 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | 登录/主页均无栏；主壳侧栏菜单 + 占位页；主题切换 + 透明字标；本地鉴权；AppIcon；Bridge/C++ 仅预留 |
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

- 冷启动：`RootView` → 未登录显示 `LoginView`；成功后进入 `ContentView` → `MainShellView`（侧栏菜单 + 占位内容区）。
- 默认后端：`LocalAuthService`（HMAC-SHA256 校验种子用户 `owner`）。
- 远程：`RemoteAuthClientStub` + `AuthService` 协议预留；细节见 [auth-client.md](./auth-client.md)。
- UI 气质对照历史 Vue：`ui/src/views/auth/LoginView.vue` @ `2f2506c`。
- **无标题栏**：登录与登录后主页一致——`WindowGroup.windowStyle(.hiddenTitleBar)` + `LoginWindowChrome`（`titlebarAppearsTransparent` / `fullSizeContentView` / 隐藏 title）；红绿灯可点，窗口可拖拽。
- **透明字标**：Assets `WordmarkLight` / `WordmarkDark` 用 `brand/mystabx-wordmark-*.png`（透明底）；侧栏小标与表单大标同源。
- **主题切换**：登录页右上角按钮；主壳侧栏脚亦有切换；`AppThemeController` 偏好键 `mystabx_theme`（默认 `dark`）。

---

## 6. 主壳导航（菜单树）

对照 [product-design.md](./product-design.md) **§5.3 原 Vue / Studio 能力 → 原生视图映射**；**不含**已取消的用户 / 角色 / 菜单 RBAC。

| 侧栏分区 | 菜单项 | 路由 (`MainRoute`) | 文档锚点 |
|---|---|---|---|
| 工作台 | 工作台 | `workbench` | §2.2 核心场景 · §5.3 总览入口 |
| 行情 | 行情表 · 自选 | `marketQuotes` · `marketWatchlist` | §5.3 行情 / 自选 |
| 交易 | 下单台 · 持仓与资金 | `tradeDesk` · `tradePositions` | §5.3 仿真交易台 / 持仓 |
| 策略 / 回测 | 策略 · 回测 | `strategies` · `backtest` | §5.3 策略工作台 / 回测页 |
| 研究 / 实验 | 研究 / 实验 | `research` | §5.3 研究 / 实验侧栏 |
| 风控 | 风控 | `risk` | §5.3 风控参数 · architecture §10 |
| 系统 | 本地偏好 · 审计 | `preferences` · `audit` | §5.3 系统设置 / 审计列表 |

源码：`Mystabx/App/Shell/`（`MainRoute` · `MainShellView` · `PlaceholderPageView`）。  
当前各路由仅为占位页（标题 + 文档摘要）；盯盘 / 下单 / 策略业务 UI 分期补齐。侧栏脚：主题切换 + 退出登录。

---

## 7. 已知限制

- 登录后主壳可切换菜单，但内容区仍为占位，尚无盯盘 / 下单 / 策略业务 UI。
- 远程鉴权未实现网络调用；会话元数据暂存 UserDefaults（口令永不落盘）。
- 未接入任何 C++ 模块；Bridge / CppCore 仅为预留。
- App Sandbox / Hardened Runtime 按模板开启；签名 Automatic。
- `DerivedData/` 为本地产物，勿提交。

---

## 8. 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.4.0 | 2026-12-07 | 主壳侧栏菜单 + 占位页（对照 product-design §5.3）；保留无栏 / 主题 / 本地登录 |
| v0.3.2 | 2026-12-07 | 登录后主页清空占位 UI；主页与登录同无栏 |
| v0.3.1 | 2026-12-07 | 登录无栏、透明字标、深浅色切换与布局权重；见 auth-client.md |
| v0.3.0 | 2026-12-07 | 登录页（对照历史 Vue）+ 本地 HMAC 鉴权 + 远程 stub；见 auth-client.md |
| v0.2.1 | 2026-12-07 | 接入 macOS `AppIcon.appiconset`（由 `brand/` 蓝底白 M 全出血派生） |
| v0.2.0 | 2026-12-07 | 整理用户新建工程：上移仓库根、`Mystabx/{App,Resources}`、Bridge/CppCore 预留；`mystabx.xcodeproj` |
| v0.1.1 | 2026-12-07 | （历史）旧 AppKit 工程上移仓库根；随后代码树曾清空 |
| v0.1.0 | 2026-12-07 | （历史）首版 AppKit 壳、ObjC++ 桥、catalog 冒烟 |
