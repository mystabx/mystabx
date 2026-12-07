# mystabx 产品设计

| 项 | 内容 |
|---|---|
| 文档版本 | v0.6.1 |
| 日期 | 2026-12-08（Asia/Shanghai） |
| 状态 | 设计稿；登录墙已接入；登录后为 **Fincept 双层顶栏 + Dashboard 演示台**（无全局 ticker）；真实行情/下单与 AppKit/C++ 桥待演进 |
| 配套文档 | [架构设计](./architecture.md) · [macOS 客户端](./macos-client.md) · [客户端鉴权](./auth-client.md) · [数据库设计](./database-design.md) · [审计 / 风险日志](./audit-logging.md) · [CTP 异步风险备忘](./ctp-async-risks.md) · [C++ CLI/配置（CLI11）](./cli-config.md) · [仓库说明](../README.md) |
| 许可证语境 | MIT No Attribution（根目录 `LICENSE`） |

---

## 1. 一句话定位

**mystabx** 是面向国内期货（优先商品期货）的开源量化交易客户端：  
用 **C++** 做可审计、高性能的因子 / 回测 / 策略运行时与 CTP 柜台接入；用 **Swift + AppKit** 做本机交互界面（UIKit 仅预留，非 iOS 工程）。默认以「本机单操作者」交付，暂不做多用户账号、角色与数据 ACL。

---

## 2. 目标用户与场景

### 2.1 用户画像（当前阶段）

| 角色 | 诉求 | 平台为其提供 |
|---|---|---|
| 个人量化研究者 / 交易者 | 本机研究、回测、仿真盯盘与下单 | 原生客户端 + C++ 核心 + CTP 仿真 |
| 开源贡献者 | 清晰模块边界、可独立构建 C++ 子系统 | 根目录 C++ 模块、文档铁律 |

**明确不做（当前）：** 机构多租户、部门数据隔离、菜单 RBAC、研究员协作账号体系。若将来恢复，须另开设计版本，不得悄悄加回旧 `sys_*` 模型。

### 2.2 核心使用场景（MVP 起）

1. **历史研究**：导入 / 回补期货 Tick 或 Bar，定义因子，批量计算。  
2. **可复现回测**：同一信号定义无未来函数；结果可钉版本。  
3. **CTP 仿真联调**：对接宏源 / SimNow 类仿真，验证行情、下单、撤单、回报、持仓资金。  
4. **研究到仿真的移交**：策略 / 信号配置版本钉死后在仿真 Runtime 加载。  
5. **本机高密度盯盘**：原生窗口流畅展示行情、K 线、盘口、持仓。  
6. **策略编辑与历史回测（原生视图）**：在客户端内编辑策略配置 / 脚本入口（执行仍在 C++ 或受控侧车进程），查看净值与成交。

---

## 3. 产品原则

| # | 原则 | 产品含义 |
|---|---|---|
| P1 | 界面与交易权威分离 | UI 可以挂；**不能**因此让仿真 / 交易状态失控 |
| P2 | 性能热点在 C++ | 因子、大规模回放、订单热路径在 C++ |
| P3 | CTP 边界极薄且可替换 | Gateway 只做柜台适配与回调入队；CTP 异步由平台吸收 |
| P4 | 默认真仿真 | 未显式双闸不得连 live |
| P5 | 本机单操作者 | 本地登录墙（种子/本地用户哈希校验）；无机构 RBAC；远程鉴权仅协议预留 |
| P6 | 原生优先 | 客户端以 Swift + AppKit 为默认实现语言；不维护 Vue / Web 前端 |

---

## 4. 能力边界

### 4.1 做

- C++ 因子引擎、回测、策略运行时、Guardian 风控、Monitor API  
- CTP Gateway（仿真起步，接口形态对齐未来实盘）  
- 本机 SQLite 权威元数据 / 流水索引 + Parquet 历史 + SHM 热行情  
- 原生客户端：盯盘、下单台、策略 / 回测 / 实验浏览、风控参数查看与受控修改  
- 订单 / 风控操作审计（操作留痕，不是权限系统）

### 4.2 不做（当前版本）

| 不做 | 说明 |
|---|---|
| Python `studio/` 研究 API / FastAPI | 已移除；研究编排改由原生 UI + C++ / 后续可选侧车 |
| Vue / Vite Web 前端 | 已移除 |
| 机构多用户 JWT / RBAC、租户、部门 ACL | 不做；本机可有本地登录墙（见 [auth-client.md](./auth-client.md)） |
| 浏览器内执行用户策略 | 禁止 |
| 云 SaaS 多租户运营 | 非目标 |

---

## 5. 原生 macOS 客户端

工程与构建步骤权威见 [macos-client.md](./macos-client.md)。

### 5.1 目标形态与语言规则

- 目录：仓库根 `mystabx.xcodeproj` / `Mystabx/{App,Resources}` / `MystabxBridge/` / `CppCore/` / `SharedOptional/`；**模板壳可编译**，业务 UI 与 AppKit 迁移分期补齐。  
- **客户端优先用 Swift + AppKit**（当前壳暂为 SwiftUI + Core Data 模板）；`SharedOptional/` 仅预留 UIKit/Catalyst，不做 iOS 工程。  
- **C / C++ / Objective-C 不是默认的客户端语言。** 只在薄桥接 C++、Metal、系统 / SDK 夹层**局部**使用。不要把 UI 层写成「先用 Objective-C++ 写 AppKit」。  
- **C++ 核心仍是计算与交易引擎**（待重建）；不把引擎改写成 Swift。Bridge/CppCore 已预留、未编入 target。  
- 图表远期可用 **Metal** / Core Graphics；热路径不经 WebView 冒充原生。  
- 品牌资源继续使用根目录 `brand/`（不进编译 target）。

### 5.2 与 C++ 的连接方式

| 方式 | 说明 | 推荐 |
|---|---|---|
| **同进程链接** | App → ObjC++ Bridge → C ABI → C++ 源（Bridge/CppCore 已预留，待接入） | **默认推荐** |
| 进程外 Monitor | UI 仅通过本机 HTTP/WS / UDS 连 `mystabx-runtime` | 可选 |

同进程时仍须：订单权威在 Runtime 状态机；Guardian 不可被 UI 线程绕过；CTP 仅 Gateway 持有。

### 5.3 原 Vue / Studio 能力 → 原生视图映射

登录后主壳为 **Fincept 双层顶栏**（见 [macos-client.md §6](./macos-client.md)）：工具栏（文件/导航等中文）+ 工作台…个人资料 模块导航；P0–P8 演示壳已接入（加密/AI对话仍占位）；演示数据，未接 CTP。下表为能力映射。

| 原能力（已移除） | 原生规划 | 现状 |
|---|---|---|
| 登录页 | **已接入**（SwiftUI，对照历史 Vue 气质；本地鉴权） | 已接入 |
| 用户 / 角色 / 菜单 / 权限管理页 | **取消**（无机构 RBAC 界面） | 不实现 |
| （本机总览） | 工作台 | **已接入**（双层顶栏 + 演示数据） |
| 行情 / 自选 / 仿真交易台 | 行情 / 股指 等 | **行情 + 股指交易台已接入**（演示数据；未接 CTP） |
| （组合 / 持仓分析） | 组合 | **已接入**（净值摘要 / 持仓地图 / 持仓表 / 成交演示） |
| 策略工作台 / 回测页 | 回测 / 策略 / 量化实验室 | **已接入**（P6 演示壳；未接引擎） |
| Studio 研究浏览 | 节点 / 代码 / 资讯 / 分析 等 | **资讯 + 节点/代码/QuantLib + 分析族已接入**（演示） |
| 系统设置 / 风控参数 | 设置 / 个人资料 | **已接入**（P8：主题/本地偏好/账号摘要；非机构 RBAC） |
| 审计列表 | 操作 / 风险事件浏览器 | 未做 |

### 5.4 明确延期

- Windows / Linux 原生或跨平台 UI  
- Web 管理台、机构 SSO / OIDC  
- 完整 IDE 级 Notebook 内嵌  
- 实盘券商合规与穿透式采集产品化包装（技术闸门可先预留）

---

## 6. 技术选型（产品口径）

| 领域 | 选择 |
|---|---|
| 计算 / 交易核心 | C++20 · CMake |
| UI | **Swift + AppKit**（仓库根 Xcode）；不选 Vue |
| 研究 API | 不再以 Python 包为一等公民 |
| 绑定 | 不使用 nanobind；Swift 经薄 ObjC++/C 桥同进程调用 C++ 核心 |
| IDL | FlatBuffers（热路径） |
| 元数据 | SQLite `data/platform/platform.db` |
| 工具 CLI | CLI11（见专用文档） |

---

## 7. 分期路线图

| 阶段 | 目标 |
|---|---|
| Phase 0 | C++ 根目录骨架、文档与 schema rev5、无 Python/Vue |
| Phase 0.5（当前） | 仓库根 SwiftUI 壳：登录 + Fincept 双层顶栏 / Dashboard（演示数据）；Bridge/C++ 待重建 |
| Phase 1 | Gateway 有界队列 + Runtime 单写者消费；Monitor 本机 API；CLI11 读配置 |
| Phase 2 | 宏源 / 仿真真实行情与下单回报；Guardian 配置版本；审计异步写 |
| Phase 3 | AppKit 盯盘 + 下单台最小闭环（同进程链 Runtime） |
| Phase 4 | 策略 / 回测原生工作流、图表增强（Metal 可选）、live 双闸产品化 |

---

## 8. 风险与已决约束（产品侧）

| 项 | 决议 |
|---|---|
| UI 技术 | Swift + AppKit；UIKit 仅预留；C/C++/ObjC 仅局部底层；不维护 Vue |
| 研究层 | 取消 Python studio 为一等 API |
| 账号体系 | 本机本地登录（哈希校验）；无机构 RBAC；远程协议预留 |
| CTP 异步 | 平台吸收（见风险备忘） |
| live | 构建开关 + 运行时 `allow_live` 双闸 |
| 目录 | C++ 模块在仓库根；`platform/` 前缀目录取消 |

---

## 9. 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.6.1 | 2026-12-08 | §5.3 设置/个人资料 P8（见 macos-client.md v0.9.2） |
| v0.6.0 | 2026-12-08 | §5.3 分析族 P7 演示壳（见 macos-client.md v0.9.1） |
| v0.5.9 | 2026-12-08 | §5.3 量化族 P6 演示壳（见 macos-client.md v0.9.0） |
| v0.5.8 | 2026-12-08 | §5.3 资讯演示台（见 macos-client.md v0.8.9） |
| v0.5.7 | 2026-12-08 | §5.3 组合演示台（见 macos-client.md v0.8.8） |
| v0.5.6 | 2026-12-08 | §5.3 股指交易台演示（见 macos-client.md v0.8.7） |
| v0.5.5 | 2026-12-08 | §5.3 行情演示台收口（见 macos-client.md v0.8.6） |
| v0.5.4 | 2026-12-08 | 终端配色降刺眼（见 macos-client.md v0.8.5） |
| v0.5.3 | 2026-12-08 | Fincept 深黑壳 + 行情多面板（见 macos-client.md v0.8.4） |
| v0.5.2 | 2026-12-08 | 工作台 3×3 + Market Pulse 精修与 PULSE 开关（见 macos-client.md v0.8.3） |
| v0.5.1 | 2026-12-08 | 顶栏热区加大；去掉中间 ticker；主网格随窗自适应；模块/工具栏中文化（见 macos-client.md v0.8.1） |
| v0.5.0 | 2026-12-08 | 登录后顶栏改为 Fincept 双层（工具栏 + 模块导航；见 macos-client.md v0.8.0） |
| v0.4.9 | 2026-12-07 | 登录后落地 Fincept 式工作台首页（演示数据；见 macos-client.md v0.7.0） |
| v0.4.8 | 2026-12-07 | 登录后改回空白画布；暂停 Fincept 顶栏 / 侧栏壳（见 macos-client.md v0.6.0） |
| v0.4.7 | 2026-12-07 | （草案）顶栏 Fincept 映射；未作为当前实现基线 |
| v0.4.6 | 2026-12-07 | §5.3 映射补主壳菜单列；登录后侧栏占位导航曾落地（现已清空） |
| v0.4.5 | 2026-12-07 | 本机登录墙（对照历史 Vue）+ 本地鉴权；见 auth-client.md |
| v0.4.4 | 2026-12-07 | 对齐重组后的 `mystabx.xcodeproj` 与 Bridge 预留目录 |
| v0.4.3 | 2026-12-07 | Xcode 工程上移仓库根 |
| v0.4.2 | 2026-12-07 | 落地 AppKit 壳；Swift+AppKit 为主 |
| v0.4.1 | 2026-12-07 | 客户端规则：优先 Swift（SwiftUI / AppKit）；C/C++/ObjC 仅局部底层 |
| v0.4.0 | 2026-12-07 | 转向原生 macOS + C++；移除 Python/Vue 与用户权限产品面 |
| v0.3.x | 2026-12-07 | 机构 Web + studio + RBAC 设计周期（作废为当前基线） |
