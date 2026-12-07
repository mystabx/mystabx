# mystabx macOS 客户端

| 项 | 内容 |
|---|---|
| 文档版本 | v0.8.3 |
| 日期 | 2026-12-08（Asia/Shanghai） |
| 状态 | 登录/主页均无栏；Fincept 双层顶栏 + Dashboard 演示台（无全局 ticker）；Assets：全出血 AppIcon + AccentColor + Wordmark；本地鉴权；Bridge/C++ 仅预留 |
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
│   │   └── Shell/               # 登录后双层顶栏 + Dashboard 壳（演示数据）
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

`ASSETCATALOG_COMPILER_APPICON_NAME=AppIcon`。Assets 要素：

| Asset | 说明 |
|---|---|
| `AppIcon` | 各尺寸同源 RGBA：`brand/mystabx-icon-app-fullbleed.png`（蓝底白 M **全出血**）；`INFOPLIST_KEY_CFBundleIconName/File=AppIcon`；勿保留无 `Assets.car` 的旧 DerivedData 副本，否则 Dock 会显示系统占位格图标 |
| `AccentColor` | 品牌蓝（对齐 AppIcon 底板）；工作台强调色用 `Color.accentColor` |
| `WordmarkLight` / `WordmarkDark` | 透明字标；顶栏/登录随深浅主题切换 |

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

- 冷启动：`RootView` → 未登录显示 `LoginView`；成功后进入 `ContentView` → `DashboardShellView`。
- 默认后端：`LocalAuthService`（HMAC-SHA256 校验种子用户 `owner`）。
- 远程：`RemoteAuthClientStub` + `AuthService` 协议预留；细节见 [auth-client.md](./auth-client.md)。
- UI 气质对照历史 Vue：`ui/src/views/auth/LoginView.vue` @ `2f2506c`。
- **无标题栏**：登录与登录后主页一致——`WindowGroup.windowStyle(.hiddenTitleBar)` + `LoginWindowChrome`（`titlebarAppearsTransparent` / `fullSizeContentView` / 隐藏 title）；红绿灯可点，窗口可拖拽。
- **透明字标**：Assets `WordmarkLight` / `WordmarkDark` 用 `brand/mystabx-wordmark-*.png`（透明底）；登录表单大标同源；登录后顶栏亦用字标。
- **主题切换**：登录页右上角可切换；主壳 `View` 菜单亦可切换；`AppThemeController` 偏好键 `mystabx_theme`（默认 `dark`）。

---

## 6. 登录后主壳（Fincept 双层顶栏）

对照 Fincept Terminal 顶栏截图重做；品牌 **mystabx**；截图橙强调映射 `AccentColor`（选中态 / ENTERPRISE 实心钮 / CHAT 描边）：

| 区域 | 内容 |
|---|---|
| 工具栏（第 1 层） | 文件 / 导航 / 视图 / 帮助 · 搜索 ⌘K · 品牌 mystabx TERMINAL · LIVE · 拖入合约提示 · UTC 时间 · ENTERPRISE · 聊天 · 退出；左侧留空避让无栏红绿灯；菜单项加大 padding + `contentShape` 热区，行高固定并 `clipped` 防与下层抢点 |
| 模块导航（第 2 层） | 工作台 · 行情 · 加密 · 股指 · 组合 · 资讯 · AI对话 · 回测 · 策略 · 节点 · 代码 · 量化实验室 · QuantLib · 设置 · 个人资料；选中态填充 Accent；切换内容区；加大 padding / `contentShape` / 固定行高 |
| 工作区标签 | 仅「工作台」：工作台 / 默认台 / 夜盘盯盘；右侧 **COMPACT** / **PULSE** 会话开关（对齐 Fincept） |
| 主网格 | 「工作台」Fincept 式 **3×3**：指数表 · 板块热力 · 风险偏好 / 涨跌榜 · 新闻 · 经济日历 / 外汇 · 商品 · Desk Note；行高随窗按比例缩放，窄窗重排 2 列 / 单列滚动；瓷砖内可滚 |
| 右侧栏 | Market Pulse 固定宽 268：风险偏好条 · 多篮子市场宽度 · 涨跌榜 · 全球快照 · 交易时段；PULSE 可隐藏；宽 < 980 自动收起给网格 |
| 底栏 | ONLINE / DEMO FEED / 当前 tab / lat / READY |

源码：`Mystabx/App/Shell/`（`DashboardShellView`、`DashboardWidgets`、`DashboardDemoData`、`TerminalPalette`）。当前为**演示数据**，未接 CTP。非 DASHBOARD 模块为占位页。

产品能力映射仍见 [product-design.md](./product-design.md) §5.3。

---

## 7. 已知限制

- 工作台为演示 UI；行情 / 下单 / 策略业务控件与真实数据源尚未接入。
- 远程鉴权未实现网络调用；会话元数据暂存 UserDefaults（口令永不落盘）。
- 未接入任何 C++ 模块；Bridge / CppCore 仅为预留。
- App Sandbox / Hardened Runtime 按模板开启；签名 Automatic。
- `DerivedData/` 为本地产物，勿提交。

---

## 8. 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.8.3 | 2026-12-08 | P1 工作台：3×3 网格对齐 Fincept Dashboard；Market Pulse 精修 + PULSE/COMPACT；强化随窗自适应 |
| v0.8.2 | 2026-12-08 | AppIcon 全套改 RGBA + 显式 CFBundleIconName/File；避免无 Assets.car 的旧构建让 Dock 显示占位图标 |
| v0.8.1 | 2026-12-08 | 加大文件/导航与模块导航点击热区；删除中间滚动 ticker；主网格随窗自适应填满；模块与工具栏菜单中文化（股指等期货语境） |
| v0.8.0 | 2026-12-08 | 登录后顶栏按 Fincept 截图改为双层（工具栏 + DASHBOARD…PROFILE 模块导航）；橙强调→Accent |
| v0.7.1 | 2026-12-07 | AppIcon 全出血重导出（去圆角白框）；AccentColor 写入并贯穿终端强调色 |
| v0.7.0 | 2026-12-07 | 登录后落地 Fincept 式工作台首页（演示数据）；恢复 `App/Shell/` |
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
