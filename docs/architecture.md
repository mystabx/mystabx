# mystabx 架构设计

| 项 | 内容 |
|---|---|
| 文档版本 | v0.6.2 |
| 日期 | 2026-12-08（Asia/Shanghai） |
| 状态 | 设计稿；「必须 / 禁止」为可验收约束；登录已接入；登录后 Fincept 双层顶栏 + Dashboard（演示数据，无全局 ticker）；`gateway/` + CTP SDK 头文件已迁入（mock 骨架） |
| 配套文档 | [产品设计](./product-design.md) · [macOS 客户端](./macos-client.md) · [客户端鉴权](./auth-client.md) · [数据库设计](./database-design.md) · [审计 / 风险日志](./audit-logging.md) · [CTP 异步风险备忘](./ctp-async-risks.md) · [C++ CLI/配置（CLI11）](./cli-config.md) · [Gateway README](../gateway/README.md) · [仓库说明](../README.md) |

> 本文描述目标架构与工程约定；Mac 壳实现见 [macos-client.md](./macos-client.md) 与仓库根 `mystabx.xcodeproj`。  
> 修订时必须抬版本号并更新文末变更记录。  
> `platform.db` 表级 DDL 以 [数据库设计](./database-design.md) 为权威（**rev5**，无用户/权限表）。  
> 注：`gateway/` 与 `gateway/third_party/ctp` 已恢复骨架；其余 C++ 模块（engine/runtime/…）仍待重建。

---

## 0. 文档范围

**在范围内：** 分层、C++ 模块划分、进程拓扑、因子核心、数据存储与交互、CTP Gateway（含异步回调吸收）、IPC、风控与操作审计、CLI/配置、**原生 macOS 客户端接入规划**、仓库布局、验收判据。

**不在范围内：** 多用户 RBAC / 租户 ACL、Vue/Web 前端、Python 研究包 API、具体类名级 API 冻结、券商商务准入细则。

---

## 1. 架构目标与铁律

### 1.1 目标一句话

在 **原生客户端 + C++ 核心**（计算引擎与 CTP Gateway 同属 C++、模块严格分离）前提下，保证：  
**行情与交易权威清晰、回调不堵、UI 崩溃不影响资金、回测无未来函数、风控不依赖不可信上层。**

### 1.2 铁律

| # | 原则 | 含义 | 违反后果 |
|---|---|---|---|
| R1 | 单写者（每类权威状态） | 订单/持仓/资金各有唯一写者 | 对账失败、竞态 |
| R2 | CTP 回调零工作量 | Gateway 回调仅拷贝入队后立即返回 | 行情堆积、断线 |
| R3 | 唯一事实来源 | 仿真/交易态以 Runtime+Gateway 对账为准，不以 UI 内存为准 | 多套账 |
| R4 | UI 不在交易依赖链 | 去掉原生 UI，Gateway+Runtime+Risk 仍可运行（可降级只平） | UI 拖垮交易 |
| R5 | 风控参数本地权威 | Guardian 只读受控配置面 | 风控被绕过 |
| R6 | 展示与执行解耦 | UI 断开不影响已加载策略的风控与撤单能力 | UI 崩溃导致失控 |
| R7 | 回测禁未来函数 | 信号可用信息集严格 ⊆ 事件时间戳之前 | 研究不可信 |
| R8 | 缺数据不编造 | 默认禁止静默插值充当成交行情 | 脏回测 |
| R9 | 默认真仿真 | 未显式准入不得连 live | 误下实盘 |
| R10 | 契约优于共享实现 | 跨进程只共享 schema/IDL 与稳定 ABI | 边界腐化 |
| R11 | Gateway 不做计算平台 | 因子/回测/复杂策略状态机不进 Gateway 进程 | Gateway 变厚难测 |
| R12 | UI 热数据不阻塞主线程 | Tick/盘口等高频流不得拖死 AppKit 主线程 | 界面卡死 |
| R13 | 用户策略受控执行 | 用户脚本不得进入 Gateway；下单意图仍经 Guardian | 逃逸、绕过风控 |
| R14 | CTP 异步由引擎吸收、对外有序 | Gateway 多线程回调只入队；Runtime 有序消费 | 竞态、错单漏单 |

---

## 2. 逻辑分层

根 README 可读图：[分层架构总览 SVG](./assets/architecture-overview.svg)。

```mermaid
flowchart TB
  subgraph UX["体验层"]
    APP[Swift 原生客户端（AppKit；仓库根）]
  end

  subgraph CPP["C++ 核心（仓库根目录）"]
    subgraph ENG["计算与执行"]
      FE[因子引擎]
      BT[回测运行时]
      SR[策略运行时]
      GR[Guardian 风控]
      MON[Monitor API]
      AUD[操作审计]
    end
    subgraph GW["Gateway"]
      MD[MdClient]
      TD[TraderClient]
      Q[回调队列]
    end
  end

  subgraph DATA["数据平面"]
    CAT[Catalog]
    HIST[(历史 Parquet)]
    META[(platform.db)]
    LOG[(审计 JSONL)]
  end

  subgraph EXT["外部"]
    SN[宏源仿真 / CTP]
    SRC[历史数据源]
  end

  APP -->|同进程 API 或本机 Monitor| MON
  SRC --> HIST
  CAT --> HIST
  FE --> HIST
  BT --> HIST
  SR --> GR
  GR -->|下单/撤单 UDS| TD
  MD -->|行情 SHM| SR
  MD --> Q
  TD --> Q
  SN <--> MD
  SN <--> TD
  SR --> AUD
  GR --> AUD
  AUD --> LOG
  MON --> SR
```

| 层 | 职责 | 非职责 |
|---|---|---|
| 体验层 | 交互、可视化、本地偏好 | 不持有订单权威、不直连 CTP |
| C++ 计算与执行 | 因子、回测、策略、风控、Monitor、审计 | 不链 CTP SDK |
| C++ Gateway | CTP 会话、编解码、入队、IPC | 不做因子与复杂策略 |
| 数据平面 | 版本化数据与元信息、缺口 | 不决策交易 |

---

## 3. 语言边界与技术选型

### 3.1 唯一计算核心：C++

| 语言 | 放什么 | 理由 |
|---|---|---|
| **C++** | 因子引擎、回测热路径、策略运行时、Guardian、Monitor、CTP Gateway | 无 GC 抖动、与 CTP 官方 C++ API 同栈；**不是**客户端 UI 的默认语言 |
| **Swift（客户端默认）** | 绝大多数界面与应用编排；**AppKit 为主** | 原生 macOS 体验；不以 iOS/UIKit 工程交付 |
| **C / Objective-C / Objective-C++（局部）** | 仅薄桥接 C++、紧密 Metal、系统/SDK 夹层 | 不是默认客户端语言；UI 层禁止用 ObjC++ 铺开 |

> **已废弃：** Python `studio/` 为一等研究 API、nanobind `studio._engine`、Vue 3 前端、Rust 计算核心。

### 3.2 C++ 内部模块（仓库根目录）

| 模块 | 目录 | 进程 | 允许依赖 CTP SDK | 说明 |
|---|---|---|---|---|
| `engine` | `engine/` | 库 | **否** | 因子算子、执行计划、PIT |
| `backtest` | `backtest/` | 库 / CLI | **否** | Replay、成本模型 |
| `runtime` | `runtime/` | `mystabx-runtime` | **否** | 策略、订单状态机、Guardian、Monitor |
| `catalog` | `catalog/` | 库或内嵌 | **否** | 数据目录、缺口 |
| `ipc` | `ipc/` | 库 | **否** | SHM/UDS、IDL 编解码 |
| `gateway` | `gateway/` | `mystabx-gateway` | **是（唯一）** | Md/Td、回调队列、IPC 发布 |

**判据：** 删除 `gateway/` 与 CTP 第三方目录后，`engine`/`backtest` 测试仍能通过。

### 3.3 禁止的越界

| 禁止 | 原因 |
|---|---|
| UI 或任意非 Gateway 进程直连 CTP | 违背 R3/R4/R6 |
| 在 Gateway 内实现完整因子平台 | 违背 R11 |
| UI 无审计可写 Guardian 阈值 | 违背 R5 |
| 再引入 Python/Vue 作为一等交易依赖链 | 与 v0.4 决策冲突 |
| 恢复多用户 ACL 却不更新本文件与 schema | 文档与实现漂移 |

### 3.4 推荐关键依赖

| 领域 | 建议 | 备注 |
|---|---|---|
| 列存 | Apache Arrow C++ / Parquet | 因子出入参优先 RecordBatch |
| IDL | FlatBuffers（热路径） | 控制面可用 JSON |
| IPC 行情 | 共享内存环 | |
| IPC 控制 | Unix Domain Socket + 长度前缀帧 | |
| 元数据 / 流水 | SQLite（`data/platform/platform.db`） | 行情热路径不进 DB |
| 构建 | CMake（根 `CMakeLists.txt`） | |
| UI | **Swift + AppKit**（仓库根 Xcode）；UIKit 仅预留；图表可 Metal（局部 C++） | 见 §12 · [macos-client.md](./macos-client.md) |
| C++ 工具 CLI | **CLI11** | 见 [cli-config.md](./cli-config.md) |

---

## 4. 进程与部署拓扑

### 4.1 逻辑进程

| 进程 | 技术 | 特权与网络 |
|---|---|---|
| `mystabx-gateway` | C++ | **唯一**允许连 CTP 前置 |
| `mystabx-runtime` | C++ | 策略、风控、IPC 客户端、Monitor；写审计 |
| `factor-worker`（可选） | C++ | CPU 密集批任务；无 CTP 网权 |
| 平台工具 CLI（规划） | C++（CLI11） | 运维/联调；不替代 Runtime 单写者 |
| 原生 App | Swift + AppKit（仓库根） | 默认同进程经薄桥链接 C++ 核心库；或只访问本机 Monitor |

开发期允许 Runtime 内嵌 mock gateway；CI 须有真进程拆分冒烟。

### 4.2 单机默认拓扑（Phase 1–2）

```text
localhost
├── mystabx-gateway        ↔ 宏源仿真 / CTP
├── mystabx-runtime        ← SHM 行情 / → UDS 下单
│     └── Monitor :8787（规划）
└── Mystabx.app（仓库根工程，壳已可编译；业务 UI 分期）
      └── 同进程桥接或连 Monitor
```

### 4.3 live 双闸

1. **构建闸：** 未定义启用宏时不链接/不编译 live 路径（实现阶段落地）。  
2. **运行闸：** `allow_live=false` 默认；须显式配置才可连实盘前置。

---

## 5. 数据存储与交互（摘要）

| 类别 | 介质 | 说明 |
|---|---|---|
| 热行情 | SHM + FlatBuffers | Gateway → Runtime |
| 历史 Tick/Bar | Parquet under `data/history/` | Catalog 索引 |
| 权威元数据 / 流水索引 | SQLite `platform.db` | 见数据库设计 rev5 |
| 审计正文 | `data/audit/*.jsonl` | 只追加；`audit_index` 可检索 |

**无：** 用户表、角色表、菜单权限、租户、部门闭包、refresh token。

---

## 6. 策略与回测

- 策略版本进入 `strategies` / `strategy_revisions`。  
- 回测必须绑定 `data_snapshot_id`；缺快照拒绝（R7/R8）。  
- 用户脚本若存在，须在受控侧车；**禁止**进入 Gateway 进程；下单意图经 Guardian（R13）。

---

## 7. 身份与权限（当前结论）

**本机单操作者。** 不实现登录、角色、菜单 ACL、行级 `data_scope`。

本地偏好与风控配置写操作仍应：

1. 走受控配置面；  
2. 产生操作审计事件（见审计文档）；  
3. 不把「能改配置」设计成多用户授权矩阵。

CTP 柜台账号 / 口令属于**柜台凭证**，不是应用内用户系统。

---

## 8. CTP Gateway

详见 [ctp-async-risks.md](./ctp-async-risks.md)。要点：

- 回调线程只做拷贝 + `try_push`；行情可丢旧，回报不可丢。  
- Runtime 单写者线程有序消费。  
- SDK 仅 `gateway/third_party/ctp`；引擎测试不得链接。

---

## 9. IPC

- 帧头骨架：`ipc/`（magic `MSTX` 等）。  
- 目标：行情 SHM；控制 UDS + FlatBuffers（`schemas/*.fbs`）。

---

## 10. 风控 Guardian

- 本地权威参数；UI 修改必须版本化（`risk_config_versions`）并审计。  
- 拒绝下单须产生 `risk.*` 审计事件。

---

## 11. 操作审计

通用异步审计用于订单 / 风控 / 设置 / 系统事件。  
**不是**用户权限或登录审计子系统。见 [audit-logging.md](./audit-logging.md)。

---

## 12. 原生客户端架构

### 12.0 语言规则（必须）

客户端优先用 **Swift + AppKit**。UIKit / Catalyst 仅预留共享位（`SharedOptional/`），不做 iOS 工程。  
**C / C++ / Objective-C 不是默认的客户端语言**：只在薄桥接 C++、紧密 Metal、系统 / SDK 夹层**局部**使用。  
不要把 UI 层写成「用 Objective-C++ 铺开 AppKit」；也不把 C++ 当作客户端主实现语言。仓库根目录的 C++ 核心仍是计算与交易引擎。

### 12.1 目录（已创建）

```text
# 仓库根 = Xcode 工程根（详见 macos-client.md）
mystabx.xcodeproj   # scheme: mystabx
Mystabx/            # App：App/ + Resources/
MystabxBridge/      # ObjC++ 薄桥预留（未编入 target）
CppCore/            # C ABI 预留（未编入 target）
SharedOptional/     # UIKit/Catalyst 预留（非 iOS target）
mystabxTests/ mystabxUITests/
docs/ brand/        # 不进编译 target
```

细节与构建步骤：[macos-client.md](./macos-client.md)。

### 12.2 主壳导航（体验层）

登录成功后进入 `ContentView` → `DashboardShellView`（Fincept 双层顶栏：深炭/海军底 + 低饱和橙选中 + 软红绿涨跌；中文菜单 + 方角模块条整行均分；P0–P8 演示壳含「设置/个人资料」；Market Pulse 可显隐；加密/AI对话仍占位；演示数据）。无标题栏与红绿灯仍由 `LoginWindowChrome` 保持。源码见 `Mystabx/App/Shell/`；细节 [macos-client.md §6](./macos-client.md)，能力映射 [product-design.md](./product-design.md) §5.3。

**禁止进未来主壳菜单：** 用户 / 角色 / 菜单 ACL / 租户管理（与 R 铁律及「本机单操作者」一致）。

### 12.3 线程模型

- UI 主线程（AppKit）：控件与轻量绑定。  
- C++ Runtime 订单线程：权威状态。  
- 行情：后台消费 → 主线程批量刷新（合并帧，避免每 Tick 全量 redraw）。

### 12.4 与旧 Web 架构差异

| 旧（已移除） | 新 |
|---|---|
| Vue → FastAPI studio → C++ | Swift（AppKit）→ 薄桥 →（同进程）C++ 核心 |
| JWT / RBAC | 无 |
| Vite `:5173` + `:8000` | 无 Web 端口依赖；Monitor 可选 |

---

## 13. 仓库布局

```text
mystabx/
├── mystabx.xcodeproj Mystabx/ MystabxBridge/ CppCore/ SharedOptional/
├── mystabxTests/ mystabxUITests/
├── CMakeLists.txt
├── gateway/                    # mystabx-gateway；SDK: gateway/third_party/ctp
├── data/ctp/                   # CTP 流文件目录（运行产物 gitignore）
├── docs/ brand/
└── LICENSE README.md
# （目标待重建）engine/ · runtime/ · catalog/ · ipc/ · backtest/
```

**现状：** Mac 客户端已落地；`gateway/` mock 骨架 + CTP 头文件已迁入（frameworks 本地放置，见 [gateway/README.md](../gateway/README.md)）。其余 C++ 模块待重建。`docs/`、`brand/` 不进 App target。

构建 Mac App：

```bash
open mystabx.xcodeproj
xcodebuild -scheme mystabx -configuration Debug -derivedDataPath DerivedData build
```

构建 Gateway：

```bash
cmake -S . -B build -DMYSTABX_BUILD_GATEWAY=ON
cmake --build build --target mystabx-gateway
# 真 SDK：先放入 gateway/third_party/ctp/lib/*.framework，再 -DMYSTABX_WITH_CTP=ON
```

---

## 14. 验收判据（摘要）

| ID | 判据 |
|---|---|
| A1 | 根 CMake 可配置；无 `studio`/`ui`/nanobind 目标 |
| A8 | engine 不链接 gateway/CTP |
| A9 | schema 无 `sys_users`/`sys_roles`/租户 ACL 表 |
| A10 | 根目录 `mystabx.xcodeproj` 可编译出 Mac App；桥接 C++ 最小符号待重建后接入 |
| R2/R14 | 回调入队与有序消费（实现阶段） |
| R9 | 默认 sim；live 双闸 |

---

## 15. 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.6.2 | 2026-12-08 | §12.2 设置/个人资料 P8（SettingsBoardView / ProfileBoardView） |
| v0.6.1 | 2026-12-08 | §12.2 分析族 P7 演示壳（AnalyticsFamilyBoardView） |
| v0.6.0 | 2026-12-08 | §12.2 量化族 P6 演示壳（QuantFamilyBoardView） |
| v0.5.9 | 2026-12-08 | §12.2 资讯 P5 演示壳（NewsBoardView） |
| v0.5.8 | 2026-12-08 | §12.2 组合 P4 演示壳（PortfolioBoardView） |
| v0.5.7 | 2026-12-08 | §12.2 股指 P3 交易台演示壳（TradeDeskView） |
| v0.5.6 | 2026-12-08 | §12.2 行情 P2 收口（Fincept 报价列 + 筛选） |
| v0.5.5 | 2026-12-08 | §12.2 终端配色降刺眼（深炭/海军、橙/涨跌降饱和） |
| v0.5.4 | 2026-12-08 | §12.2 Fincept 深黑壳 + MarketsBoardView 行情多面板 |
| v0.5.3 | 2026-12-08 | §12.2 工作台 3×3 + Market Pulse 精修（PULSE/COMPACT） |
| v0.5.2 | 2026-12-08 | §13 恢复 `gateway/` + `third_party/ctp` 骨架；启用说明见 gateway README |
| v0.5.1 | 2026-12-08 | §12.2 顶栏热区加大；去掉中间 ticker；主网格随窗自适应；模块/工具栏中文化 |
| v0.5.0 | 2026-12-08 | §12.2 登录后 Fincept 双层顶栏（工具栏 + 模块导航） |
| v0.4.9 | 2026-12-07 | §12.2 登录后 Fincept 式工作台首页（演示数据） |
| v0.4.8 | 2026-12-07 | §12.2 登录后空白画布；暂停 Fincept / 侧栏壳 |
| v0.4.7 | 2026-12-07 | （草案）顶栏 Fincept + 工作台壳；未作为当前实现基线 |
| v0.4.6 | 2026-12-07 | §12.2 主壳导航（对照 product §5.3）；登录后侧栏占位曾落地 |
| v0.4.5 | 2026-12-07 | 客户端本地鉴权协议层与登录墙；见 auth-client.md |
| v0.4.4 | 2026-12-07 | 对齐用户新建工程重组：`mystabx.xcodeproj`、`Mystabx/{App,Resources}`、Bridge 预留 |
| v0.4.3 | 2026-12-07 | Xcode 工程上移仓库根（去掉嵌套 `macos/`） |
| v0.4.2 | 2026-12-07 | 落地 AppKit 壳；Swift+AppKit 为主；UIKit 仅预留 |
| v0.4.1 | 2026-12-07 | 客户端规则：优先 Swift（SwiftUI / AppKit）；C/C++/ObjC 仅局部底层 |
| v0.4.0 | 2026-12-07 | C++ 上移根目录；原生客户端规划；移除 Python/Vue 与 RBAC 架构章节 |
| v0.3.x | 2026-12-07 | platform/ + studio + Vue + 机构权限（废止为当前基线） |
