# mystabx 实现差距（对照设计稿）

| 项 | 内容 |
|---|---|
| 日期 | 2026-12-08（Asia/Shanghai） |
| 对照文档 | 产品 **v0.6.1** · 架构 **v0.6.2** · macOS 客户端 **v0.9.2** · 鉴权 **v0.1.18** · 数据库 **v0.5.0（schema rev5）** · 审计 v0.2.1 · CTP 异步 v0.2.1 · CLI11 v0.2.1 |
| 对照代码 | `/Users/x/Documents/mystabx` |

仓库处于 **Phase 0.5**：Mac 客户端已整理到仓库根并可编译；登录后 Fincept 双层顶栏 + Dashboard 演示台已落地；`gateway/` mock 骨架与 CTP SDK 头文件已迁入（真交易逻辑未接）；其余 C++ 模块与 Bridge 业务未落地。

---

## 1. 已落地、且与新设计方向一致

| 项 | 现状 |
|---|---|
| 仓库根 Xcode | `mystabx.xcodeproj`（scheme `mystabx`）；`xcodebuild` Debug 可过 |
| App 目录 | `Mystabx/App` + `Mystabx/Resources`；Groups 与磁盘一致 |
| 登录墙 | SwiftUI `LoginView` + 本地 HMAC 鉴权 |
| 登录后主壳 | Fincept 终端壳 `DashboardShellView`（深炭/海军 + 低饱和橙选中 + 软红绿；方角热区整行均分 + P0–P8 演示壳 + Market Pulse；加密/AI对话仍占位） |
| 桥接预留 | `MystabxBridge/` · `CppCore/` · `SharedOptional/` 在磁盘与工程 Groups 中；**无** target membership |
| Gateway 骨架 | `gateway/` → 二进制 `mystabx-gateway`；mock 回调队列；SDK 头在 `gateway/third_party/ctp/include`；frameworks 本地 `lib/`（gitignore） |
| 测试目录 | `mystabxTests/` · `mystabxUITests/` |
| 文档 / 品牌隔离 | `docs/` · `brand/` 不进编译 target |
| Schema 设计稿 | `docs/database-design.md` 仍为 rev5 约定（代码 DDL 待重建） |

---

## 2. 只有骨架 / 未做

| 模块 | 现状 |
|---|---|
| 原生业务 UI | 工作台为演示控件；无真实盯盘 / 下单 / 策略；AppKit 迁移未做 |
| C++ 模块树 | `gateway/` 已恢复 mock 骨架；`engine` / `runtime` / `catalog` / `ipc` 等仍待重建 |
| CTP 真连接 | 头文件已入库；macOS frameworks 需本机放入 `gateway/third_party/ctp/lib/`；Md/Td 逻辑未实现 |
| C++ ↔ App 桥 | Bridge/CppCore 仅 README 预留 |
| CMake / CLI / 审计实现 | 根 `CMakeLists.txt` 仅挂 gateway；CLI11 / 审计代码未落地 |
| FlatBuffers / 示例 | 待重建 |

---

## 3. 已明确删除、勿再当缺口补回

| 项 | 说明 |
|---|---|
| FastAPI / `studio.*` | 用户要求移除 |
| Vue 前端与 RBAC 管理页 | 用户要求移除 |
| 登录 JWT、Argon2 用户表、数据权限拦截 | 产品取消 |
| nanobind `studio._engine` | 绑定目录已删 |
| 嵌套 `mystabx/mystabx/` Xcode 布局 | 已上移仓库根，勿再嵌套同名目录 |

---

## 4. 优先缺口（新基线）

1. 将模板壳演进为 AppKit 主窗口（或明确保留 SwiftUI 并改产品措辞）。  
2. 重建最小 C++ 模块 + C ABI，接入 `MystabxBridge` / `CppCore`。  
3. CMake / CLI11 / 配置与 live 双闸。  
4. 有界回调队列 + Runtime 单写者（mock）。  
5. 审计只追加路径。  
6. App 侧盯盘 / 下单最小闭环（替换演示数据）。

---

## 5. 变更记录

| 日期 | 说明 |
|---|---|
| 2026-12-08 | 架构 v0.5.2：迁入 `gateway/` + CTP SDK 头文件 / mock 骨架；frameworks 本地放置 |
| 2026-12-08 | 对照升至产品 v0.6.1 / 架构 v0.6.2 · 客户端 v0.9.2 · 鉴权 v0.1.18：P8 设置/个人资料 |
| 2026-12-08 | 对照升至产品 v0.6.0 / 架构 v0.6.1 · 客户端 v0.9.1 · 鉴权 v0.1.17：P7 分析族 |
| 2026-12-08 | 对照升至产品 v0.5.9 / 架构 v0.6.0 · 客户端 v0.9.0 · 鉴权 v0.1.16：P6 量化族 |
| 2026-12-08 | 对照升至产品 v0.5.8 / 架构 v0.5.9 · 客户端 v0.8.9 · 鉴权 v0.1.15：P5 资讯 |
| 2026-12-08 | 对照升至产品 v0.5.7 / 架构 v0.5.8 · 客户端 v0.8.8 · 鉴权 v0.1.14：P4 组合 |
| 2026-12-08 | 对照升至产品 v0.5.6 / 架构 v0.5.7 · 客户端 v0.8.7 · 鉴权 v0.1.13：P3 股指交易台 |
| 2026-12-08 | 对照升至产品 v0.5.5 / 架构 v0.5.6 · 客户端 v0.8.6 · 鉴权 v0.1.12：P2 行情收口 |
| 2026-12-08 | 对照升至产品 v0.5.4 / 架构 v0.5.5 · 客户端 v0.8.5 · 鉴权 v0.1.11：终端配色降刺眼 |
| 2026-12-08 | 对照升至产品 v0.5.3 / 架构 v0.5.4 · 客户端 v0.8.4 · 鉴权 v0.1.10：Fincept 深黑壳 + P2 行情多面板 |
| 2026-12-08 | 对照升至产品 v0.5.2 / 架构 v0.5.3 · 客户端 v0.8.3 · 鉴权 v0.1.9：P1 工作台 3×3 + Market Pulse 精修 |
| 2026-12-08 | 客户端 v0.8.2：AppIcon RGBA + 显式 IconName；清除无 Assets.car 旧构建导致的 Dock 占位图标 |
| 2026-12-08 | 对照升至产品/架构 v0.5.1 · 客户端 v0.8.1 · 鉴权 v0.1.8：顶栏热区加大；删除中间 ticker；主网格随窗自适应；模块/工具栏中文化 |
| 2026-12-08 | 对照升至产品/架构 v0.5.0 · 客户端 v0.8.0 · 鉴权 v0.1.7：Fincept 双层顶栏（工具栏 + DASHBOARD…PROFILE） |
| 2026-12-07 | 客户端 v0.7.1：AppIcon 全出血重导出 + AccentColor；对照仍为产品/架构 v0.4.9 · 鉴权 v0.1.6 |
| 2026-12-07 | 对照升至产品/架构 v0.4.9 · 客户端 v0.7.0 · 鉴权 v0.1.6：Fincept 式工作台首页（演示数据） |
| 2026-12-07 | 对照升至产品/架构 v0.4.8 · 客户端 v0.6.0 · 鉴权 v0.1.5：登录后空白画布；Fincept 暂停 |
| 2026-12-07 | （撤回）产品/架构 v0.4.7 · 客户端 v0.5.0 顶栏 Fincept 草案 |
| 2026-12-07 | 对照升至产品/架构 v0.4.6 · 客户端 v0.4.0：主壳侧栏菜单 + 占位页（现已清空） |
| 2026-12-07 | 对照升至架构 v0.4.4 / 客户端 v0.2.0：代码清空后重组用户新建 Xcode 工程 |
| 2026-12-07 | 对照升至 v0.4.3：Xcode 工程上移仓库根（旧树，随后清空） |
| 2026-12-07 | 对照升至 v0.4.2：AppKit 壳与桥接已落地（旧树） |
| 2026-12-07 | 对照升至 v0.4.1：客户端改为 Swift 优先（SwiftUI / AppKit） |
| 2026-12-07 | 按 v0.4.0 架构重写差距表；剔除 Python/Vue/RBAC 待办 |
