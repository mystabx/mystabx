# mystabx macOS 客户端

| 项 | 内容 |
|---|---|
| 文档版本 | v0.9.2 |
| 日期 | 2026-12-08（Asia/Shanghai） |
| 状态 | 登录/主页均无栏；Fincept 终端壳模块演示至 P8（设置/个人资料）；Assets：AppIcon + AccentColor + Wordmark；本地鉴权；Bridge/C++ 仅预留 |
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

对照 Fincept Terminal：**深炭/海军底（非纯黑）**、等宽大写气质、**低饱和橙**仅用于选中/描边（卡片头勿整条高亮橙）、**软绿 LIVE**、**软红 LOGOUT / 涨跌**、**方角块**+加大热区；中文菜单保留。品牌字标用 AppIcon 蓝（`brand`），chrome 橙与 `AccentColor` 蓝分离。

| 区域 | 内容 |
|---|---|
| 工具栏（第 1 层） | 文件 / 导航 / 视图 / 帮助 · SEARCH ⌘K · mystabx TERMINAL · LIVE · ENTERPRISE（橙描边软底）· CHAT（橙描边）· LOGOUT（软红描边）；方角块 + 大 padding/`contentShape` |
| 模块导航（第 2 层） | 工作台…个人资料：整行均分铺满、方角块、软橙底+底边选中条、hover 高亮、等宽字重、加大热区 |
| 工作区标签 | 仅「工作台」：COMPACT / PULSE 方角开关（软橙选中） |
| 主网格 | 「工作台」**3×3** 炭色标题条 + 左侧细橙条；随窗自适应 |
| 行情 | `MarketsBoardView`：指数/外汇/商品/涨跌多面板（NAME·LAST·CHG·CHG%·HIGH·LOW）+ 筛选 + 选中看图占位（宽屏左右、窄屏上下） |
| 股指 | `TradeDeskView`（P3）：自选 + K 线占位 + 盘口/买卖票 + 持仓/委托 blotter（本地演示，不路由 CTP） |
| 组合 | `PortfolioBoardView`（P4）：净值摘要 + 持仓地图/板块配置 + 持仓表 + 成交演示（自适应） |
| 资讯 | `NewsBoardView`（P5）：快讯列表 + 分类/影响筛选 + BREAKING 可选 + 详情（自适应） |
| 量化族 | `QuantFamilyBoardView`（P6）：回测 / 策略 / 节点 / 代码 / 量化实验室 / QuantLib 可切换壳+演示交互 |
| 分析 | `AnalyticsFamilyBoardView`（P7）：顶栏「分析」+ 子导航（期权曲面热力示意 / 筛选器 / 关系图 / 估值 / 地缘） |
| 设置 | `SettingsBoardView`（P8）：主题偏好 / Pulse·COMPACT·密度本地偏好 / 凭证摘要 / 关于 |
| 个人资料 | `ProfileBoardView`（P8）：账号与会话摘要 / 本机单操作者口径 / 退出登录 |
| 右侧栏 | Market Pulse 固定 268；宽 < 980 或关 PULSE 时收起 |
| 底栏 | ONLINE / DEMO FEED / tab / lat / READY |

源码：`Mystabx/App/Shell/`。演示数据，未接 CTP / 引擎。加密 / AI对话仍占位。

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
| v0.9.2 | 2026-12-08 | P8 设置/个人资料：主题与本地偏好、账号会话摘要 |
| v0.9.1 | 2026-12-08 | P7 分析族：分析顶栏 + 曲面/筛选/关系/估值/地缘演示壳 |
| v0.9.0 | 2026-12-08 | P6 量化族：回测/策略/节点/代码/实验室/QuantLib 演示壳 |
| v0.8.9 | 2026-12-08 | P5 资讯：快讯列表 / 分类影响筛选 / BREAKING 可选 / 详情 |
| v0.8.8 | 2026-12-08 | P4 组合：净值摘要 / 持仓地图与配置 / 持仓表 / 成交演示 |
| v0.8.7 | 2026-12-08 | P3 股指交易台：自选 / K 线占位 / 盘口买卖票 / 持仓委托 blotter（演示） |
| v0.8.6 | 2026-12-08 | P2 行情收口：Fincept 列（NAME/LAST/CHG/CHG%/HIGH/LOW）+ 面板筛选真过滤 |
| v0.8.5 | 2026-12-08 | 配色降刺眼：深炭/海军底、橙饱和与面积下调（卡片头细条）、涨跌红绿降饱和；模块导航整行均分铺满；保留终端风与热区 |
| v0.8.4 | 2026-12-08 | Fincept 深黑/橙/方角壳层；模块导航热区美化；P2 行情多面板 + 选中看图占位 |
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
