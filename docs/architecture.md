# mystabx 架构设计

| 项 | 内容 |
|---|---|
| 文档版本 | v0.3.25 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | 设计稿；「必须 / 禁止」为可验收约束 |
| 配套文档 | [产品设计](./product-design.md) · [数据库设计](./database-design.md) · [认证与加密](./auth-security.md) · [数据权限拦截](./data-permission-intercept.md) · [审计 / 风险日志](./audit-logging.md) · [CTP 异步风险备忘](./ctp-async-risks.md) · [C++ CLI/配置（CLI11）](./cli-config.md) · [仓库说明](../README.md) |
| 外部参考 | CTP 异步风险摘要：[微信文章](https://mp.weixin.qq.com/s/ilaiLHhTQ02IZscygPS5Ew)（见备忘，**非**产品对标）；CLI11 用法灵感：[微信文章](https://mp.weixin.qq.com/s/v2TFhr-TQqKNG8nefVBOZw)（见 [cli-config.md](./cli-config.md)，**非**工具产品对标） |

> 本文描述目标架构与工程约定，不包含实现代码。  
> 修订时必须抬版本号并更新文末变更记录。  
> `platform.db` 表级 DDL 与软删细则以 [数据库设计](./database-design.md) 为权威；本文只写架构落点与强制点。  
> **文档同步：** 凡改变产品行为或系统边界的功能 / schema / 安全改动，须在同一任务内更新 `docs/`（及 README 索引/版本）；详见 Project `principles/docs-sync-with-features.md`。

---

## 0. 文档范围

**在范围内：** 分层、两语言边界、C++ 内模块划分、进程拓扑、因子核心、**数据存储与交互**、**身份 / 租户 / 组织数据隔离 / RBAC / 菜单权限**、**策略编辑与受控回测**、CTP Gateway（含原生异步回调风险与有序吸收）、IPC、风控与审计、**平台 C++ 工具 CLI/配置约定（CLI11）**、**前端性能架构**、部署、仓库布局、验收判据。  

**不在范围内：** 具体类名级 API 冻结、券商商务准入、实盘开通流程细则（仅保留接口与闸门）。

---

## 1. 架构目标与铁律

### 1.1 目标一句话

在 **Python 研究层 + C++ 核心**（计算引擎与 CTP Gateway 同属 C++、模块严格分离）前提下，保证：  
**行情与交易权威清晰、回调不堵、研究/前端崩溃不影响资金、回测无未来函数、风控不依赖不可信上层、前端高数据量交互可保持流畅。**

### 1.2 铁律

| # | 原则 | 含义 | 违反后果 |
|---|---|---|---|
| R1 | 单写者（每类权威状态） | 订单/持仓/资金各有唯一写者 | 对账失败、竞态 |
| R2 | CTP 回调零工作量 | Gateway 回调仅拷贝入队后立即返回 | 行情堆积、断线 |
| R3 | 唯一事实来源 | 仿真/交易态以 Runtime+Gateway 对账为准，不以 Python/浏览器内存为准 | 多套账 |
| R4 | Python/前端不在交易依赖链 | 去掉研究进程与浏览器，Gateway+Runtime+Risk 仍可运行（可降级只平） | 研究/UI 拖垮交易 |
| R5 | 风控参数本地权威 | Guardian 只读受控配置面 | 风控被绕过 |
| R6 | 展示/研究与执行解耦 | Notebook/UI 断开不影响已加载策略的风控与撤单能力 | UI 崩溃导致失控 |
| R7 | 回测禁未来函数 | 信号可用信息集严格 ⊆ 事件时钟之前 | 研究不可信 |
| R8 | 缺数据不编造 | 默认禁止静默插值充当成交行情 | 脏回测 |
| R9 | 默认真仿真 | 未显式准入不得连 live | 误下实盘 |
| R10 | 契约优于共享实现 | 跨语言/跨进程只共享 schema/IDL 与稳定 ABI | 边界腐化 |
| R11 | Gateway 不做计算平台 | 因子/回测/复杂策略状态机不进 Gateway 进程 | Gateway 变厚难测 |
| R12 | 前端热数据隔离响应式 | Tick/盘口等高频流不得默认塞进深层 Vue reactive | 页面卡死 |
| R13 | 用户策略受控执行 | 用户 Python 只在沙箱 Worker 跑；禁止进 Gateway/C++ 进程；禁止浏览器执行；下单意图仍经 Guardian | 主机逃逸、绕过风控 |
| R14 | CTP 异步由引擎吸收、对外有序 | Gateway 多线程回调只入队；Runtime **有序事件总线 / 核心订单线程**串行（或严格排队）消费；UI 与策略看到平台语义，不直暴露原生乱序线程 | 竞态崩溃、成交乱序、错单漏单 |

---

## 2. 逻辑分层

根 README 可读图：[分层架构总览 SVG](./assets/architecture-overview.svg)（UI · studio/FastAPI · platform/gateway · SQLite/Parquet/SHM）。

```mermaid
flowchart TB
  subgraph UX["体验层"]
    UI[Vue 3 前端]
    NB[Notebook / CLI]
    PY[Python studio SDK]
  end

  subgraph CPP["C++ 核心"]
    subgraph ENG["计算与执行模块"]
      FE[因子引擎]
      BT[回测运行时]
      SR[策略运行时]
      GR[Guardian 风控]
      MON[Monitor API]
      AUD[审计]
    end
    subgraph GW["接入模块 Gateway"]
      MD[MdClient]
      TD[TraderClient]
      Q[回调队列]
    end
  end

  subgraph DATA["数据平面"]
    CAT[Catalog]
    HIST[(历史 Parquet)]
    META[(元信息/日历)]
    LOG[(审计日志)]
  end

  subgraph EXT["外部"]
    SN[SimNow / CTP]
    SRC[历史数据源]
  end

  UI -->|HTTP/WS Monitor| MON
  NB --> PY
  PY -->|nanobind| FE
  PY --> BT
  PY --> CAT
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
| 体验层 | 交互、实验、可视化 | 不持有订单权威、不直连 CTP |
| C++ 计算与执行 | 因子、回测、策略、风控、Monitor、审计 | 不链 CTP SDK |
| C++ Gateway | CTP 会话、编解码、入队、IPC | 不做因子与复杂策略 |
| 数据平面 | 版本化数据与元信息、缺口 | 不决策交易 |

---

## 3. 语言边界与技术选型

### 3.1 两语言方案（唯一计算核心）

| 语言 | 放什么 | 理由 |
|---|---|---|
| **Python** | 研究 API、Notebook、实验管理、数据接入编排、报表胶水 | 研究员生态；迭代快 |
| **C++** | 因子引擎、回测热路径、策略运行时、Guardian、Monitor、**以及** CTP Gateway | 无 GC 抖动、与 CTP 官方 C++ API 同栈、可复用既有仿真工程经验；避免第三语言分裂维护 |

> v0.1 草案曾规划 Rust 因子核心；**自 v0.2 起废弃该边界**，统一为 C++ 核心。文档与仓布局不得再引入 Rust 作为一等公民计算层。

### 3.2 C++ 内部模块边界（必须写清）

同属 C++，但**不得**揉成单进程上帝库：

| 模块 | 目录建议 | 进程 | 允许依赖 CTP SDK | 说明 |
|---|---|---|---|---|
| `engine` | `platform/engine` | 库 / 随 Runtime 或研究扩展加载 | **否** | 因子算子、执行计划、PIT |
| `backtest` | `platform/backtest` | 库 / CLI | **否** | Replay、成本模型 |
| `runtime` | `platform/runtime` | `mystabx-runtime` | **否** | 策略、订单状态机、Guardian、Monitor |
| `catalog` | `platform/catalog` | 库或内嵌 | **否** | 数据目录、缺口 |
| `ipc` | `platform/ipc` | 库 | **否** | SHM/UDS、IDL 编解码 |
| `gateway` | `platform/gateway` | `mystabx-gateway` | **是（唯一）** | Md/Td、回调队列、IPC 发布 |

**判据：** 删除 `platform/gateway` 与 CTP 第三方目录后，`engine`/`backtest` 测试仍能通过。

### 3.3 禁止的越界

| 禁止 | 原因 |
|---|---|
| Python 进程 `dlopen` CTP 并在回调里算信号 | 违背 R2/R4 |
| 浏览器或前端直连 CTP 前置 | 违背 R3/R4/R6；安全与权威失控 |
| 在 Gateway 内实现完整因子平台 | 违背 R11 |
| 研究进程/前端可写 Guardian 阈值（无审计） | 违背 R5 |
| 再引入 Rust/Go 等作为第二计算核心 | 维护与 ABI 成本；与 v0.2 决策冲突 |

### 3.4 推荐关键依赖

| 领域 | 建议 | 备注 |
|---|---|---|
| Python↔C++ | **nanobind**（唯一绑定栈） | 发布 `studio._engine`；**不**并行维护 pybind11 |
| 列存 | Apache Arrow C++ / Parquet | 因子出入参优先 RecordBatch |
| 研究 DF | Polars（主）/ pandas（兼容） | |
| IDL | FlatBuffers（热路径） | 控制面可用 JSON |
| IPC 行情 | 共享内存 SPSC/MPSC 环 | |
| IPC 控制 | Unix Domain Socket + 长度前缀帧 | |
| 元数据 / 流水 / RBAC | SQLite（`data/platform/platform.db`）→ 可换 Postgres | 行情热路径不进 DB；见 §8 |
| 构建 | CMake（C++）· uv/poetry（Python）· Vite（前端） | |
| 前端 | Vue 3 + Vite + TS；大表默认 **vxe-table**（已有 AG Grid 许可方可替换）；图 Lightweight Charts / uPlot；策略编辑 Monaco | 见第 12 节、§6.1b |
| 日志 | 结构化 JSON + trace_id | |
| C++ 工具 CLI/配置 | **CLI11**（header-only） | `mystabx-gateway` / `mystabx-runtime` / backtest·catalog CLI / 远期聚合 `platform` CLI；`envname`、子命令、自动 help/version、ParseError 退出码；细节见 [cli-config.md](./cli-config.md) |

---

## 4. 进程与部署拓扑

### 4.1 逻辑进程

| 进程 | 技术 | 特权与网络 |
|---|---|---|
| `mystabx-gateway` | C++ | **唯一**允许连 CTP 前置 |
| `mystabx-runtime` | C++ | 策略、风控、IPC 客户端、Monitor API；写审计 |
| 研究扩展 | Python 进程加载 C++ `studio._engine` | 无 CTP 网权；可只读数据 |
| `factor-worker`（可选） | C++ 可执行文件 | CPU 密集批任务；无 CTP 网权 |
| `strategy-worker` | 受控 Python 沙箱进程 | 加载用户策略 revision；只回连本机 API；**无 CTP 网权** |
| 平台工具 CLI（规划） | C++（CLI11） | 运维/联调入口：`doctor`、`query_*`、可选受控仿真意图子命令；**不**替代 Runtime 单写者；见 [cli-config.md](./cli-config.md) |
| Vue 前端 | 浏览器静态资源 | 只访问 Monitor / Studio API（本机或反向代理）；含 Monaco，不执行策略 |

开发期允许 Runtime 内嵌 **mock gateway**；CI 须有真进程拆分冒烟。  
C++ 二进制参数面统一走 CLI11（CLI > env > 默认；口令禁止推荐 argv），与 `start.sh` 邻接脚本用退出码协作。

### 4.2 单机默认拓扑（Phase 1–2）

```text
localhost
├── mystabx-gateway        ↔ SimNow
├── mystabx-runtime        ↔ shm://md + uds://control
│     └── Monitor :8787      ↔ Vue DevServer / 静态托管
├── Python studio 包 + studio._engine
├── ui/（Vite 构建产物）
└── data/                  （含 platform.db：catalog / sys_* RBAC·菜单 / 流水）
```

单机默认仍用同一套 `sys_*` 表：种子 `local-owner`（`is_local_owner=1`）绑定 `owner`（及 analyst/trader）角色与 Monitor/Studio/System 菜单；不必先配多角色，但鉴权路径与机构相同（见 §8.7）。

### 4.3 机构试点拓扑（Phase 3）

```text
研究 VLAN                交易 VLAN
Jupyter/SDK/Vue ──API──► runtime + guardian
数据机 catalog/历史仓 ←── 只读
                         gateway → 柜台专线/VPN
```

研究网与交易网可切断；切断后 Runtime 进入「只平不开 / 暂停开仓」（可配）。

---

## 5. 跨进程通信

### 5.1 选型结论

| 通道 | 方案 | 理由 |
|---|---|---|
| 行情（Tick/Bar） | **共享内存环形队列** + FlatBuffers | 本机吞吐与延迟 |
| 下单/撤单/回报/控制 | **UDS** 长度前缀 + IDL | 背压、错误码、超时 |
| 研究↔引擎 | **进程内 nanobind**；大批量可 Arrow 文件/IPC 到 worker | 体验简单；不双轨 pybind11 |
| 前端↔系统 | **HTTP + WebSocket**（Monitor API） | 浏览器友好；**不**把 SHM 直接暴露给浏览器 |
| 多机扩展（远期） | SHM/UDS 前加 Aeron/NATS 适配器 | 首期不绑定云总线 |

### 5.2 报文类型（逻辑）

| 类型 | 方向 | 内容 |
|---|---|---|
| `MdTick` | GW → Runtime | 合约、时间戳、价量、档位（schema 版本化） |
| `MdStatus` | GW → Runtime | 连/断、重连中、交易日切换 |
| `OrderNew` / `OrderCancel` | Runtime → GW | 含 `client_order_id` |
| `OrderReport` | GW → Runtime | 受理/拒单/部成/全成/撤成等 |
| `Query*` | Runtime → GW | 持仓、资金、订单（启动对账） |
| `Heartbeat` | 双向 | 超时触发 Guardian 保护 |

### 5.3 会话与版本

- IPC schema 带 `schema_version`；主版本不兼容则拒绝握手。  
- `client_order_id` 全局唯一，贯穿审计与前端展示。  
- Gateway 重启后 Runtime **必须**查询对账。

---

## 6. 研究层（Python）

### 6.1 包结构（建议）

顶层 `studio/` **本身就是 Python 包根**，不再套一层与仓库同名的 `mystabx/` 包裹。导入形如：

```python
from studio.auth import ...
from studio.settings import ...
from studio.factor import ...
from studio.strategy import Strategy  # 用户策略基类
```

子包按**用户侧基础功能**划分，不把一切塞进笼统包名：

```text
studio/
  __init__.py
  auth/          # 身份与权限（RBAC 客户端）；不另拆 permission/
  settings/      # 系统/用户设置（客户端）
  data/          # 数据访问：Catalog、历史读取、缺口
  factor/        # 因子定义 → 编译为引擎计划
  strategy/      # 策略基类、校验、版本客户端（供 UI/Notebook 共用）
  experiment/    # 实验管理、快照（避免再套一层 studio/）
  backtest/      # 回测编排、取报告
  sim/           # 仿真只读状态、受控发单意图（经 Runtime API）
```

| 子包 | 功能 | 说明 |
|---|---|---|
| `auth` | 登录身份、角色、权限检查 | 选用 `auth/` 同时覆盖身份与权限，避免再拆 `permission/` 出现两套入口 |
| `settings` | 系统与用户设置 | 工作区、默认数据根、Monitor 地址、界面偏好等 |
| `data` | 数据访问 | 只读 Catalog/历史；摄入编排走此包，不直写交易态 |
| `factor` | 因子定义与提交计算 | 计划编译后交给 `platform/engine`（扩展模块 `studio._engine`） |
| `strategy` | 可运行策略定义 | 统一 `Strategy` API、源码校验提示、版本元数据客户端 |
| `experiment` | 实验管理 | 元数据、快照、产物索引 |
| `backtest` | 回测编排 | 提交任务、取报告；热路径在 `platform/backtest` |
| `sim` | 仿真交互 | 只读状态与受控意图，仍经 Guardian |

**与 `platform/` 的边界：** `studio.auth`、`studio.settings`、`studio.strategy` 是**用户侧 API**（供 Notebook、脚本、以及 `ui/` 间接使用同一套契约）。身份映射、RBAC 强制、配置与风控参数、策略正文落库的**权威实现**仍在 `platform/`（Runtime / Monitor）。研究进程不得无审计地改 Guardian 阈值（R5）；权限判断以服务端为准，客户端只作展示与预检。

C++ 绑定以扩展模块 `studio._engine` 形式加载（由 `platform/bindings` 构建），不再使用 `mystabx._engine` 包名。

### 6.1b 策略编辑与受控回测

<a id="61b-策略编辑与受控回测"></a>

与 Notebook / 本地 SDK **并存**：UI 负责编辑体验与可视化；执行路径与 `studio.backtest` 一致，最终行情回放与撮合在 `platform/backtest`，遵守 PIT（R7）。

#### 策略接口（用户脚本必须遵守）

用户脚本**不得**被当作任意主机程序执行。须子类化平台提供的基类（示意）：

```python
from studio.strategy import Strategy

class MyStrategy(Strategy):
    def on_start(self, ctx): ...
    def on_bar(self, bar, ctx): ...      # 或 on_tick
    def on_order(self, report, ctx): ...
    def on_stop(self, ctx): ...
```

- `ctx` 仅暴露白名单能力：读当前行情切片、账户只读视图、`submit_order` / `cancel_order`（回测里进入撮合适配器；仿真里进 Guardian）。  
- **禁止**默认开放：`subprocess`、任意 `socket`、写仓库外路径、动态 `ctypes` 加载、改环境风控文件。导入白名单由 Worker 强制。  
- 静态/加载时校验：必须存在 `Strategy` 子类；禁止顶级「立即下单」副作用。

#### 保存、版本与实验

| 对象 | 存储 | 说明 |
|---|---|---|
| 策略正文 + revision | SQLite（platform 权威）+ 可选 `data/artifacts/strategies/<id>/rN.py` | `code_hash`、作者、`created_at`、备注 |
| 回测任务 | SQLite | 绑定 `strategy_id@revision`、`data_snapshot_id`、品种、区间、成本参数 |
| 回测产物 | `data/artifacts/` + 实验索引 | 净值、成交、持仓轨迹、指标；与 §8 D5 一致 |

#### 运行拓扑（硬约束）

```mermaid
flowchart LR
  UI[Vue Monaco 编辑器] -->|HTTP Studio API| MON[Monitor / Studio 网关]
  MON --> AUTH[RBAC]
  AUTH --> STORE[(策略版本库)]
  AUTH --> W[策略 Worker 沙箱进程]
  W -->|回调意图| BT[platform/backtest]
  PQ[(Parquet)] --> BT
  BT --> ART[artifacts]
  ART --> UI
```

| 禁止 | 原因 |
|---|---|
| 浏览器 `eval`/Pyodide 跑用户策略作为权威回测 | 不可控、难审计、易与真引擎分叉 |
| 把用户脚本 `dlopen` 进 Gateway 或 Runtime C++ 进程 | 违背 R11/R13；拖垮柜台路径 |
| Worker 以平台特权用户无 jail 运行 | 机构不可接受 |

Worker 要求（首期最低集）：独立进程、CPU/内存/时间限额、工作目录与可读数据根只读挂载、网络默认关闭（除回连本机 Monitor）、全程 `actor`/`trace_id` 审计。容器化可在 Phase 3 加强。

回测读历史：与 §8.4.3 相同——按快照扫 Parquet，信号不使用未来数据。

### 6.2 因子与实验

- **已决：** 引擎快路径为声明式**表达式 + 白名单 UDF**；任意 Python 循环**不是**因子快路径。  
- 完整 Python 用于策略编辑 / 研究慢路径（`studio.strategy` + 沙箱 Worker）：编排信号与下单逻辑，回测与因子计算仍走 `platform` 并遵守 PIT。两条路径不得混为一谈。  
- 每个特征带 `asof_ts`；PIT 在引擎内强制。  
- 实验记录：`experiment_id`、`code_hash`、`data_snapshot_id`、`params`、`engine_version`、`created_by/at`。

### 6.3 与 C++ 引擎绑定

```text
Python FactorSpec  --compile-->  C++ ExecutionPlan
                               |
                               +--> 历史 RecordBatch 流执行
                               +--> Arrow / numpy 缓冲回传 Python
```

- panic/异常：C++ 异常转为 Python 异常；禁止泄漏裸 `std::terminate` 到解释器无包装。  
- GIL：长计算段释放 GIL（nanobind 惯例）。  
- SDK 对引擎输出默认只读视图或显式 `copy()`，禁止静默改写后冒充引擎结果。

---

## 7. 因子计算与回测核心（C++）

### 7.1 计算模型

- **批式**：按日/合约分区扫 Parquet，生成因子矩阵。  
- **流式**：Tick/Bar 增量更新窗口；与批式共用算子语义与测例。  
- **执行计划**：算子 DAG；合约维可并行；时间维保持因果。

### 7.2 点时与对齐

| 规则 | 说明 |
|---|---|
| 因果窗口 | 仅用 ≤ 当前事件的样本 |
| 会话感知 | 夜盘/日盘、集合竞价可配 |
| 合约生命周期 | 上市外为 NA，不填零假装有行情 |
| 连续合约 | `rule_id` 版本化；因子声明原始或连续 |

### 7.3 性能策略

1. 列式扫描 + 延迟物化。  
2. 热算子 SIMD / 多线程（合约维）。  
3. 大截面中间结果可落盘。  
4. 基准进 CI。  
5. 缓冲池复用 Arrow/自研 arena。

### 7.4 回测

`ReplayCursor::seek(ts)` 顺序产生事件；与仿真 LiveSource 在策略接口上一致。  
成本模型（手续费、滑点、延迟）可插拔；默认保守。

---

## 8. 数据存储与数据交互

> 本章给出可落地的存储分层、目录约定与端到端数据流。  
> 与既有决策一致：行情 SHM、控制面 UDS、IDL 用 FlatBuffers（`schemas/`）；`studio.data` / `studio.auth` / `studio.settings` 为用户侧 API，权威校验与持久化执行在 `platform/`；前端只连 Monitor / Studio API；禁未来函数、PIT、单写者、Gateway 回调零工作量。

### 8.1 数据分类与访问模式

| 类别 ID | 数据 | 典型访问模式 | 写者（权威） | 读者 |
|---|---|---|---|---|
| D1 | 历史行情：Tick / K 线 / 盘口快照 | 按合约+日期（或时间范围）**顺序扫描**；偶发缺口报告；极少点查 | 摄入管道（校验后落盘） | `platform/engine`、`platform/backtest`、`studio.data` |
| D2 | 合约/品种目录、交易日历、连续合约规则 | **按主键点查** + 全量小表缓存；变更低频 | `platform/catalog`（经受控写入） | 全栈只读 |
| D3 | 实时行情（盘中） | **高频只读扇出**；内存热路径；可选异步落盘 | Gateway→SHM；Runtime 消费 | Runtime 策略、Monitor→`ui/`（抽样后） |
| D4 | 因子与特征矩阵 | 批写后按实验/合约区间扫描；研究侧随机读切片 | `platform/engine` 写出；编排来自 `studio.factor` | `studio.experiment`、`ui/` 大表 |
| D5 | 实验与回测结果 | 按 `experiment_id` 点查元数据；报告/明细按需扫描 | Runtime/编排写产物；元数据进库 | 研究用户、`ui/` |
| D6 | 仿真/交易流水：委托、成交、持仓、资金 | 按 `client_order_id`/账户**点查**；按时间范围审计扫描；盘中以内存为权威 | `platform/runtime`（单写者） | Monitor、`studio.sim`、`ui/` |
| D7 | 权限与系统设置 | 点查为主；变更低频、必须审计 | **权威在 `platform/`**：`sys_tenants` / `sys_depts` / `sys_users` / `sys_roles` / `sys_user_roles` / `sys_menus` / `sys_role_menus` / `sys_role_depts` + `settings`；`studio.auth`/`settings` 只做客户端 API | 全栈 |
| D8 | 审计日志 | **只追加**；按时间/`trace_id`/`actor`/`client_order_id` 检索；热路径仅入队 | Runtime / Monitor / Catalog / FastAPI 写（异步） | 合规查询、运维；细则见 [审计 / 风险日志](./audit-logging.md) |

### 8.2 存储选型与分层（少而明确）

目标：**研究+仿真首期尽量少组件**——列存文件 + 一个嵌入式关系数据库 + 内存热路径；不为堆砌引入独立时序集群或分布式对象存储。

| 层 | 含义 | 放什么 | 介质 |
|---|---|---|---|
| 热（在线） | 盘中、毫秒～秒级 | 实时行情、订单/持仓内存态 | SHM 环 + Runtime 内存；Monitor 快照 |
| 温（研究/仿真日） | 当日～数年可扫描 | 历史 Tick/Bar、因子产物、实验报告 | **Parquet**（列存）+ **Arrow** 进程内 |
| 冷（归档） | 合规与备份 | 旧交易日行情、审计卷、快照包 | 同构 Parquet/日志文件拷贝到归档盘；manifest 索引 |

**按类别的明确推荐：**

| 类别 | 推荐存储 | 理由 | 首期不做 |
|---|---|---|---|
| D1 历史行情 | **Parquet**（按 `symbol`/`date` 或 `freq`/`symbol`/`year` 分区） | 中国期货量级下扫描友好；与 Arrow/`platform/engine` 零拷贝衔接；易做 `data_snapshot_id` | 独立 ClickHouse/Influx 集群 |
| D2 元数据 | **SQLite** 表 + 可选导出 JSON/Parquet 只读副本 | 点查与事务变更简单；单机机构够用；可迁 Postgres | 一上来强依赖外部 DB |
| D3 实时行情 | **SHM + FlatBuffers**；可选「收盘后」或异步线程写当日 Parquet journal | 热路径不经 DB；落盘不得阻塞 Gateway 回调（R2） | 每 Tick 同步写 SQL |
| D4 因子 | **Parquet**（`data/factors/...`）+ 元数据行在 SQLite | 大矩阵列存；实验可复现 | 把因子矩阵塞进 SQLite BLOB |
| D5 实验/回测 | 元数据 **SQLite**；大文件 **Parquet/JSON 报告** 落 `data/artifacts/` | 可检索 + 大对象外置 | 仅散落无索引的文件 |
| D6 交易流水 | 盘中 **Runtime 内存权威**；落库 **SQLite**（或按日滚动）；导出 Parquet 供研究 | 满足单写者与对账；点查订单 | 多进程各写一套账 |
| D7 权限/设置 | **SQLite**（`platform` 权威库；`sys_*` + `settings`） | API 在 `studio.*`，存储与强制在 `platform/`；**租户谓词 + 菜单 RBAC + data_scope**，见 §8.7 | 仅放在前端 localStorage；独立 `sys_permissions` 表（首版不做）；云 SaaS 运营面 |
| D8 审计 | **只追加 JSONL**（按日切割）+ SQLite `audit_index`（可延迟） | 热路径 `try_push` 入有界环/队列；写线程批量落盘；交易风险类禁止静默丢 | 复杂 ELK 首期必选；见 [audit-logging.md](./audit-logging.md) |

嵌入式库文件建议路径：`data/platform/platform.db`（catalog、RBAC、settings、订单流水、实验元数据分 schema/表前缀）。PII 主密钥、JWT 签名密钥与 CTP 账号**永不**入库明文；走本地密钥文件 / 环境变量（见 [认证与加密](./auth-security.md)）。

### 8.3 `data/` 目录（按功能，不按语言）

顶层仓库已有 `data/`；**实验产物并入 `data/artifacts/`**，不再另用与功能重复的根级 `experiments/` 作为权威路径（若本地已有空目录可忽略，文档以本章为准）。

```text
data/
  meta/                          # 亦可由 SQLite 导出的只读缓存
    instruments.snapshot.parquet
    calendar.parquet
    continuous_rules/RULE_v1.json
  history/
    ticks/symbol=rb2501/date=2025-01-02/*.parquet
    bars/freq=1m/symbol=rb2501/year=2025/*.parquet
    depth/…                      # 盘口快照（若有）
  journal/                       # 可选：盘中行情异步落盘
    date=2025-01-02/*.parquet
  factors/
    experiment_id=E123/…
  artifacts/
    experiments/E123/meta.json   # 亦可只存 SQLite，文件侧放报告
    experiments/E123/report.json
    backtests/…
  platform/
    platform.db                  # SQLite 权威：元数据、权限、设置、流水、实验索引
  audit/
    date=2025-01-02.jsonl
  manifests/
    snapshot_<id>.json           # 文件清单 + 校验和 → data_snapshot_id
```

`studio.data` 只通过 Catalog API / 受控路径读上述布局，禁止策略代码随意拼绝对路径绕过清单。

### 8.4 端到端数据交互

#### 8.4.1 总览

```mermaid
flowchart TB
  subgraph ingest["摄入"]
    SRC[外部数据源/回补]
    PYI[studio.data 编排]
    VAL[platform/catalog 校验写入]
  end

  subgraph store["存储"]
    PQ[(Parquet 历史/因子)]
    DB[(SQLite platform.db)]
    AUD[(audit JSONL)]
    SHM[SHM 行情环]
  end

  subgraph compute["platform 计算与执行"]
    ENG[engine]
    BT[backtest]
    RT[runtime + Guardian]
    GW[gateway]
  end

  subgraph users["用户侧"]
    RAPI[studio.* API]
    UI[ui Vue]
  end

  SRC --> PYI --> VAL
  VAL --> PQ
  VAL --> DB
  GW -->|FlatBuffers| SHM --> RT
  RT --> DB
  RT --> AUD
  PQ --> ENG
  PQ --> BT
  ENG --> PQ
  RAPI -->|绑定/IPC| ENG
  RAPI -->|HTTP 鉴权后| DB
  RT -->|Monitor WS/HTTP| UI
  RAPI --> UI
  GW <-->|UDS 订单 FlatBuffers| RT
```

#### 8.4.2 历史接入与入库

1. `studio.data` 编排供应商/文件源（Python）。  
2. 调用 `platform/catalog`（或同进程库）做 schema/时间戳单调/合约合法性校验。  
3. 写 Parquet 分区；更新 `manifests/` 与 SQLite 中的 dataset 版本。  
4. 产出缺口报告；**默认禁止静默插值**（R8）。

协议：入库工具与引擎之间以 **Arrow/Parquet** 为主；不必对每个历史文件走 FlatBuffers。

#### 8.4.3 因子 / 回测如何读历史（零拷贝与 PIT）

1. `studio.factor` / `studio.backtest` 提交计划（含合约、区间、`data_snapshot_id`、连续合约 `rule_id`）。  
2. `platform/engine` 或 `backtest` 按 manifest **固定快照**打开 Parquet，内存映射或 Arrow 批量读入。  
3. 计算仅使用 ≤ 事件时钟的样本（R7）；结果写 `data/factors/` 或回测产物，元数据进 SQLite。  
4. Python 侧通过 `studio._engine` 拿 Arrow 表；大块避免无谓 copy。

#### 8.4.4 实时行情路径

```text
CTP → gateway（回调只入队）→ 编码 FlatBuffers → SHM
    → runtime 策略/聚合
    → Monitor 抽样/聚合 → WebSocket → ui（shallowRef / 图表自有 buffer）
    → （可选）异步 journal 线程写 data/journal（失败只打点，不反压回调）
```

盘中**不以 DB 为行情权威**。前端禁止直连 SHM/CTP。

#### 8.4.5 研究 Python 取数

| 需求 | API | 后端 |
|---|---|---|
| 读历史 / 缺口 | `studio.data` | Parquet + Catalog |
| 权限预检 | `studio.auth` | 问 `platform` 权威（Monitor 或本地 RPC），不信任本机缓存做强制 |
| 设置读写 | `studio.settings` | 读可缓存；写必须经 platform 审计事务 |
| 提交因子 | `studio.factor` | `studio._engine` → `platform/engine` |
| 保存/加载策略 | `studio.strategy` | platform 策略版本库 |
| 提交策略回测 | `studio.backtest` + strategy revision | `strategy-worker` → `platform/backtest` |

#### 8.4.6 前端大量数据交互

衔接 §12：`ui/` ↔ Monitor（HTTP 快照 + WS 增量，可二进制/MessagePack；盘中行情帧可与 FlatBuffers 同源或转码）。  
因子大表：经 Studio API 拉 Arrow/Parquet 切片或分页，**虚拟滚动**；热 Tick 不进深层 `reactive`。

#### 8.4.7 下单与回报

```text
ui / studio.sim → Monitor API（鉴权）→ runtime 意图
  → Guardian → UDS FlatBuffers → gateway → CTP
  → 回报回调入队 → UDS → runtime 状态机（单写者）→ SQLite 流水 + audit JSONL
  → Monitor WS 通知 ui
```

### 8.5 协议用在哪条链路

| 链路 | 协议 |
|---|---|
| Gateway ↔ Runtime 行情 | **FlatBuffers over SHM** |
| Gateway ↔ Runtime 订单/控制 | **FlatBuffers over UDS** |
| Runtime ↔ 引擎内部、历史扫描 | Arrow / Parquet |
| studio ↔ engine | nanobind + Arrow |
| ui ↔ Monitor | HTTP/JSON + WebSocket（可二进制）；管理类可用 JSON |
| 权限/设置/实验元数据 | SQL（SQLite）经 platform API，**不是**前端直连 DB 文件 |

### 8.6 一致性与正确性

| 主题 | 约定 |
|---|---|
| 时钟 | 事件时间优先用交易所时间戳；本地入库记 `ingest_ts`；回测按事件时间排序 |
| 交易日历 | `data/meta` + SQLite；夜盘归属规则版本化 |
| 换月 / 连续合约 | 显式 `rule_id`；因子与回测报告必须记录所用规则 |
| 复权 | 期货主路径用原始成交价；若提供复权列则**分列分版本**，禁止默默覆盖原始价 |
| 迟到 / 断线 | 实时以柜台为准；历史回补走缺口报告；Gateway 重连后 Runtime **查询对账** |
| 可复现 | 实验钉死 `data_snapshot_id` + `engine_version` + `code_hash` + `rule_id` |

### 8.7 安全与权限（数据访问）

边界保持用户已确认口径：

- **用户侧**：`studio.auth`、`studio.settings`、以及 `ui` 上的登录态、菜单树展示与预检。  
- **权威**：`platform` 内 `sys_*` 租户/组织/RBAC/菜单表与强制点（Monitor handlers、写 Catalog、读敏感流水、改 settings、改角色菜单授权、改 data_scope）。  
- **表级权威文档**：[数据库设计](./database-design.md)（DDL：`schemas/sql/platform_v1.sqlite.sql`，`schema_migrations.version = 4`）。  
- **登录会话与静态加密**：[认证与加密](./auth-security.md)（JWT access + refresh；口令 Argon2id；PII 字段级 AES-GCM；Gateway 不验用户 JWT；会话须携带 `tenant_id`）。  
- **行级数据权限强制与性能路径**：[数据权限拦截](./data-permission-intercept.md)（请求级 Principal、API+查询双层拦截、部门闭包缓存、默认拒绝与旁路）。

#### 8.7.1 身份 / 租户 / 组织 / RBAC / 菜单表（D7）

| 表 | 职责 | 架构要点 |
|---|---|---|
| `sys_tenants` | 租户 | 硬隔离边界；种子 `local` |
| `sys_depts` | 租户内组织/部门树 | `parent_id`；`(tenant_id, code)` 部分唯一 |
| `sys_users` | 用户；`tenant_id`/`dept_id`；`status`；`is_local_owner`；口令哈希与 PII；可选 `data_scope` | 活跃 `(tenant_id, username)` 部分唯一；口令不可逆 |
| `sys_roles` | 角色；租户内 `code`；**`data_scope`** | 菜单与行级范围都经角色落地 |
| `sys_user_roles` | 用户↔角色 | 复合主键；软删后复权 = 复活行；应用层保证同租户 |
| `sys_menus` | **租户内**菜单树；`permission`；路由 | 首版无独立 permissions 表 |
| `sys_role_menus` | **角色菜单授权** | 鉴权：用户→角色→菜单/`permission`（本租户） |
| `sys_role_depts` | `data_scope=custom` 部门白名单 | 软删后复权 = 复活行 |
| `sys_refresh_tokens` | refresh **哈希**；带 `tenant_id` | 明文 refresh 不入库 |
| `sys_crypto_keys` | PII/相关密钥**元数据** | 平台级（无 `tenant_id`）；原始密钥在 `data/secrets/` / env |

**租户 + 菜单权限 + 数据范围流：**

```text
管理员维护本租户 sys_menus / sys_depts
        │
        ├─► 按角色勾选菜单 → UPSERT/复活 sys_role_menus
        └─► 设角色 data_scope（custom → sys_role_depts）
        │
        ▼
登录 / 会话：绑定 tenant_id + user_id + dept_id
        → sys_user_roles → 角色集合
        → 并集菜单树 + permission（仅本租户）
        → 计算有效 data_scope（角色并集，用户字段可再收紧）
        │
        ├─► ui：侧栏/按钮预检；列表预过滤
        └─► platform API：强制 tenant_id 谓词 + permission + 行级 data_scope
```

写路径（租户、部门、用户、角色、菜单、授权、settings）一律经 `platform`，变更应进审计；`studio.auth` 不得本地伪造授权结果充当强制。

**行级拦截（摘要，细则见 [数据权限拦截](./data-permission-intercept.md)）：** 鉴权中间件绑定请求级 Principal（`tenant_id` / `user_id` / `dept_ids` / `effective_data_scope`）；功能 `permission` 在 API 层强制；`tenant_id` + `owner_dept_id`/`owner_user_id` 谓词在查询/Repository 层强制；部门子树闭包进程内缓存并在组织/角色变更时失效；默认拒绝；管理旁路不得跳过本租户谓词。

| 资源 | 控制要点 |
|---|---|
| 跨租户任意资源 | **禁止**；缺 `tenant_id` 匹配即拒绝（共享 catalog 只读除外） |
| 合约/行情历史 | 共享 catalog；角色可再限品种池；默认研究角色只读 |
| 实验结果 / 策略 | `tenant_id` + `data_scope`（`owner_user_id` / `owner_dept_id`）；未授权不可读路径 |
| 交易流水 | 同上；仿真交易员 / 风控角色；研究只读角色默认可配隐藏资金细节 |
| 设置与风控阈值 | 租户内写操作双闸：权限 + 审计；无审计不生效（R5） |
| 菜单 / 按钮 / 管理 API | 本租户 `sys_role_menus` + `permission`；前端藏入口且服务端再鉴权 |
| 用户口令 / PII | 口令只哈希；PII 密文信封；见认证文档 |

#### 8.7.2 软删除（产品可见行为 ↔ 存储）

除 `schema_migrations` 外，业务表均带 `is_deleted` + `deleted_at`（ISO-8601 UTC）。架构强制：

1. **列表、登录身份、菜单展开、鉴权查询**一律 `is_deleted = 0`（含角色菜单与 `sys_role_depts` 展开）。  
2. **连接表**（`sys_user_roles`、`sys_role_menus`、`sys_role_depts`）：撤销 = 软删；再次授予 = 将同行 `is_deleted` 置 0 并刷新 `granted_at`/`granted_by`，禁止为同一 `(a,b)` 再 INSERT。  
3. **非 FK 自然键**（`sys_tenants.code`、租户内 `username`/角色 `code`/菜单 `code`/部门 `code`、settings key）：软删后允许新活跃行复用同名（部分唯一索引）。  
4. **FK 父业务键**（被他表 `REFERENCES`）：硬 UNIQUE，软删仍占键；需同键再建则先复活或改键/物理清理（见库表设计 §3.3）。  
5. `status=disabled` 与软删正交：禁用可逆且仍占键；软删表示管理面移除。

### 8.8 分期建设

| 阶段 | 存储与交互交付 |
|---|---|
| Phase 0–1 | `data/history` Parquet + manifests；SQLite 中 catalog/日历 + **`sys_*` 租户/部门/RBAC/菜单种子（rev4）**；`studio.data` / `studio.auth` 读路径；引擎扫 Parquet |
| Phase 2 | Runtime 流水落 SQLite（带 `tenant_id`）；audit JSONL；Monitor 快照/WS；可选 `data/journal`；登录后按本租户菜单树裁剪前端路由 |
| Phase 3 | 租户/部门/菜单权限管理面与多用户流程；`data_scope` 强制验收；实验 ACL；归档拷贝；Postgres/MySQL 可选迁移；多盘冷温分离演练 |

首期**不**依赖：分布式时序库、消息总线云服务、前端直连数据库文件。


## 9. CTP 仿真对接（C++ Gateway）

### 9.1 内部结构

```text
mystabx-gateway
├── ctp/MdClient · TraderClient
├── queue/                 # 有界队列；回报高优先
├── ipc/ShmMarketPublisher · UdsControlServer
├── session/               # 重连、交易日、心跳
└── conf/                  # 默认 sim；live 双闸
```

### 9.2 回调纪律（硬约束）

1. 回调线程：**只**拷贝 → `try_push` → 返回。  
2. 禁止：重锁业务、写盘、RPC、算因子、刷日志。  
3. 队列满：行情可丢旧保新并打点；**交易回报禁止静默丢**。

### 9.2.1 原生 CTP 异步多线程风险（设计必须规避）

<a id="921-原生-ctp-异步多线程风险设计必须规避"></a>

CTP 官方回调**不是**单线程顺序泵：行情 / 报单 / 成交 / 撤单 / 资金等可落在**独立线程**，到达时刻相对策略假设常**无序**。若 Gateway 或研究进程在回调里直接改仓、算信号、跨线程碰 Python GIL，典型后果是：同步竞态与崩溃、成交乱序导致重复/漏单、死锁、C++ 对象生命周期 UAF。完整条目与外部参考 URL 见 [CTP 异步风险备忘](./ctp-async-risks.md)。

**mystabx 吸收方式（与 R2/R14 一致）：**

| 层级 | 做什么 | 谁看到什么 |
|---|---|---|
| Gateway | 吸收原生多线程：拷贝入队、编码、IPC；不跑策略 | 实现者；用户不可见 |
| Runtime | 有序事件总线 / 核心订单线程消费队列；订单·持仓·资金**单写者**状态机 | 策略 API、Guardian、审计 |
| studio / UI | 只经 Studio API / Monitor；**禁止** `dlopen` CTP 或直连前置 | 有序（或明确标注的）平台事件与快照 |

> 引擎（Gateway + Runtime）吸收异步；UI 与策略在合适路径上看到**有序语义**，而不是 CTP 线程时间线。

### 9.3 仿真渠道与生产形态

| | 宏源仿真（当前优先） | SimNow（可选/历史） | 生产形态（预留） |
|---|---|---|---|
| 前置 | 配置化（见 `deploy/config/hongyuan.toml.example`） | 配置化 | 配置化 |
| 代码路径 | `channel=hongyuan` | `channel=sim` / simnow | `channel=live` 同接口 |
| 凭证 | 环境变量或 `*.local.toml`（**不入库**） | 同上 | 本地准入 + 密钥文件 |
| 开源默认 | **仅仿真**；SDK 头文件可入库，framework 本机放置 | 可选 | 需构建 flag + 本地准入文件 |

CTP 官方 SDK 落点：`platform/gateway/third_party/ctp/`（`MYSTABX_WITH_CTP=ON`）。本阶段文档与示例**不**分发 SimNow 账号。

### 9.4 下单时序

```mermaid
sequenceDiagram
  participant S as Strategy Runtime
  participant G as Guardian
  participant I as UDS
  participant T as TraderClient
  participant C as CTP

  S->>G: OrderIntent
  G-->>S: Reject（若越限）
  G->>I: OrderNew
  I->>T: 转 CTP 字段
  T->>C: ReqOrderInsert
  C-->>T: 回报回调入队
  T->>I: OrderReport
  I->>S: OrderReport
  S->>S: 状态机 + 审计
```

### 9.5 有序事件总线与可选串行自动化语义

<a id="95-有序事件总线与可选串行自动化语义"></a>

1. **默认（Phase 2）：** Gateway 多路回调 → 有界队列 → Runtime **单一订单写者线程**（或等价串行执行器）按入队顺序推进状态机；策略 `on_order` / 持仓视图由此派生。行情可与订单分队列，但**不得**在无同步前提下让策略回调并发改同一账户权威态。  
2. **可选扩展（映射产品 Phase 2–3，不改产品身份）：** 对规则/脚本化自动交易层提供「发单 → 等待平台结果 → 下一条」的**串行外观**（内部仍走 Guardian + Gateway），降低中小团队自管异步的成本。详见 [产品 §10 分期](./product-design.md#10-分期路线图) 与 [风险备忘 §3](./ctp-async-risks.md#3-缓解方向--产品能力映射不改产品身份)。  
3. **禁止：** 把「策略自己在 CTP 回调线程里多线程拼单」写成推荐路径；稳定性优先于 DIY 原生异步。

---

## 10. 策略运行时、订单状态机与风控

### 10.1 订单状态

`PendingNew → New → PartiallyFilled → Filled`；`PendingCancel → Canceled`；可 `Rejected`。  
唯一写者：Runtime 订单模块（R1）。回报进入该写者前必须先经 Gateway 队列与 Runtime 事件总线（R14），禁止多线程回调直接写权威态。

### 10.2 Guardian 最小规则

单笔最大手数、最大持仓、日内亏损熔断（只平不开）、下单流控、链路失联保护、无交易员角色不能开仓。  
参数：`risk.toml` + 版本号；变更写审计。

### 10.3 三模式同一路径

| 模式 | Market Source | Execution Sink |
|---|---|---|
| Backtest | ReplayCursor | 模拟撮合 |
| Sim | Gateway SHM | Gateway UDS → SimNow |
| Live（远期） | Gateway SHM | Gateway UDS → 实盘 |

---

## 11. Monitor API（供前端与运维）

Runtime（或并列小服务）暴露：

| 接口 | 用途 |
|---|---|
| `GET /health` | 存活 |
| `GET /v1/snapshot` | 持仓、资金、连接状态只读快照 |
| `WS /v1/stream` | 行情摘要、委托回报、告警（可二进制帧） |
| `POST /v1/intent/*` | 受控意图（需角色；仍经 Guardian） |
| `GET /v1/audit` | 审计查询（租户隔离；实现见 [audit-logging.md](./audit-logging.md)） |

- 默认绑 `127.0.0.1`；机构部署经反向代理与鉴权。  
- **前端只许走 Monitor / 研究 API**，不许直连 Gateway SHM/UDS 或 CTP。

---

## 12. 前端性能架构

> 锚点：产品文档已定 **Vue 3 + Vite**，明确不采用 Layui。本节给出可验收的技术约束。

### 12.1 在整体架构中的位置

```text
浏览器 Vue SPA  --HTTP/WS-->  Monitor API / 研究只读 API
                ✗ 禁止      CTP / Gateway SHM / 风控配置裸写
```

- 关掉浏览器不影响 Runtime/Gateway（R4/R6）。  
- 仓库落点：本仓 `ui/`（首期）；若未来独立前端仓，须仍遵守同一 API 契约。

### 12.2 为何 Vue 3，为何不 Layui / 默认不用 React

| 选项 | 架构评价 |
|---|---|
| **Vue 3 + Vite + TS** | 国内团队生态好；Composition API 便于把「热路径」移出组件深层状态；Vite 构建快。配合虚拟表与 Canvas 图可支撑机构面板。**默认推荐。** |
| React | 同等可做成高性能台；非性能银弹。若团队无强偏好，不另开默认栈。 |
| Layui | 偏多页后台 CRUD；虚拟滚动、细粒度更新、现代工程化与 TS 支持弱；高频 Tick 易退化为整表/整页刷 DOM。**禁止作为交易/研究主框架。** |

### 12.3 推荐前端技术栈（落地）

| 能力 | 推荐 | 备注 |
|---|---|---|
| 框架 | Vue 3 + Vite + TypeScript | Composition API |
| 表格 | 默认 **vxe-table**（必须虚拟滚动） | 仅当使用方已有 AG Grid 许可时允许替换，不作为默认依赖 |
| K 线/走势 | **Lightweight Charts** 或 **uPlot** | Canvas；避免 SVG 全量 DOM |
| 盘口/Tick 列表 | 自研浅层组件或虚拟列表 | 不要用厚重树组件包每笔 |
| 状态 | Pinia 仅低频 UI | 热行情用模块级 store / 闭包缓冲 |
| 传输 | WebSocket；必要时 MessagePack/FlatBuffers | 增量更新，禁全量刷 |
| 解析 | Web Worker | 解压/解码/预聚合 |

### 12.4 性能硬约束（必须遵守）

1. **禁止**把每个 Tick 对象 `reactive()` / 深层 `ref` 进组件树。  
2. 热缓冲使用 **`shallowRef`**、**标记原始对象**、或放在 **Vue 响应系统之外**，渲染层按帧（`requestAnimationFrame`）抽样提交。  
3. 图表：数据进图表库自身 buffer，**不要**为每个点建 Vue VNode。  
4. 表格：只渲染可视行；列多时考虑列虚拟化。  
5. 分流：行情 WS 一路、委托/告警一路，避免单通道头阻塞。  
6. 主线程预算：解码与统计进 Worker；UI 线程只做差分 patch。  
7. 断线重连后先拉 snapshot 再接增量，避免空洞状态。

### 12.5 前端目录建议

```text
ui/
  package.json
  vite.config.ts
  index.html
  src/
    main.ts
    app/           # 壳、路由
    layouts/       # AppShell：顶栏分区 + 侧栏 + 内容区
    views/
      auth/        # LoginView：左右分栏登录
      workbench/   # 工作台首页（无侧栏）
      market/ studio/ sim/ risk/ system/
    styles/        # tokens、base、auth-page（登录专用）
    features/
      market/      # WS 客户端、环形缓冲、rAF 刷新
      grid/        # 表格封装
      chart/       # Lightweight Charts 封装
      strategy/    # Monaco 编辑器、版本列表、回测表单与报告
    shared/api/    # Monitor / Studio API 类型
    shared/auth/
  public/brand/    # 设计稿 wordmark/icon（PNG 透明底；登录/顶栏/工作台用 <img>，浅底用 wordmark-dark、深底用 wordmark-light）
```

壳布局约定：登录页独立全屏（品牌 wordmark 置顶左角）；登录后默认 `/workbench`。蓝色顶栏一级分区对齐 Stabx 参考：左侧固定宽度 Logo 槽（与侧栏同宽）→ 工作台 / 交易中心 / 策略中心 / 数据中心 / 系统管理 → 右侧主题/通知/用户；**MYSTABX 字标（`wordmark-on-brand.png`）仅在左侧 Logo 槽内水平垂直居中并加大（高 32px，留出 50px 顶栏上下空隙，不溢出 224px 槽宽）**，不占整条顶栏中轴；**仅「工作台」选中时底部白色短下划线**，其它分区选中只用高亮底；头像字取自显示名（有汉字取末两字，纯拉丁取首字母）；顶栏与侧栏链接禁用原生拖拽幽灵图。内容区内边距为 `6px`。工作台无侧栏，主内容区留空（不渲染横幅与状态卡，也不显示页标题）。其余分区侧栏只展示该分区参考菜单（交易：行情/终端/持仓/委托；策略：实验室/回测/优化/组合；数据：渠道/合约/日历/对账/复盘；系统：用户/风控/日志/设置/合规/压测），菜单项左右贴齐侧栏边，无底部环境脚。弹窗标题栏左侧色条 + 图标关闭，保存/取消带图标；浅色主题下拉白底。系统管理六项为功能页，不是占位文案：用户列表查询表单（分段筛选全部/个人/机构 + 搜索 +「查询」）提交 `GET /v1/admin/users`（`q` / `mode`，不随输入即时过滤；模式列按字典 `solo→个人` / `institution→机构` 只显示中文；用户/角色/菜单/权限/审计列表接 **vxe-table** 美化表头、32px 紧凑行高、收紧标签与操作列；绑定角色下拉来自 `GET /v1/admin/roles`）；风控预检 `GET/PUT /v1/admin/risk`；运行日志为审计列表；系统设置 `GET/PUT /v1/settings/workspace`；合规取证 `GET /v1/admin/compliance`；压测静默 `GET/POST /v1/admin/stability`。用户/风控/合规/压测仍是进程内预检副本（不写 Guardian、不连 CTP）。**角色/菜单/权限**走 `/v1/admin/roles|menus|permissions`，读写 `data/platform/platform.db` 的 `sys_roles` / `sys_menus` / `sys_role_menus`（权限码派生自 `sys_menus.permission`；缺库时按 DDL 种子自动创建）。用户管理页不显示页标题。RBAC 管理面路由仍不进主侧栏。列表页底部分页条默认每页 30。主题经 `data-theme` + tokens 作用于内容区与浅色侧栏。

策略编辑器推荐 **Monaco Editor**（VS Code 同款内核）：Python 高亮、只读 diff 看 revision。编辑器内容经 API 保存；**不**在浏览器解释执行用户策略。

### 12.6 前端验收判据（架构级）

| ID | 判据 | 期望 |
|---|---|---|
| F1 | 模拟 1000+ Tick/s 写入热缓冲 | 交互（滚动/切换）仍可用；CPU 不持续打满单核到不可用 |
| F2 | 10 万行因子表 | 虚拟滚动首屏可交互，无整表 DOM |
| F3 | 断开 UI | Runtime 策略与风控仍按配置工作 |
| F4 | 抓包/代码审 | 无 CTP 前置地址出现在前端配置默认值 |
| F5 | 策略回测 | 仅经 Studio API；Worker 沙箱外无用户代码；报告可打开 |

---

## 13. 数据流总图（摘要）

> 完整分类、存储选型与协议分工见 **§8**。此处保留两条最常用摘要图。

### 13.1 研究 / 因子批计算

```mermaid
flowchart LR
  P[studio.factor] -->|Plan| E[platform/engine]
  C[catalog + manifest] --> E
  H[(Parquet history)] --> E
  E -->|Arrow| P
  E --> F[(data/factors)]
  P --> X[(SQLite 实验元数据 + artifacts)]
  X --> UI[ui Studio 视图]
```

### 13.2 仿真盘中

```mermaid
flowchart LR
  CTP[CTP] --> GW[platform/gateway]
  GW -->|SHM FlatBuffers| RT[platform/runtime]
  RT --> ST[Strategy]
  ST --> GU[Guardian]
  GU -->|UDS FlatBuffers| GW
  GW --> CTP
  RT --> DB[(platform.db 流水)]
  RT --> MON[Monitor API]
  MON -->|WS| UI[ui]
  RT --> AU[(audit JSONL)]
```

---

## 14. 机构化关注点

### 14.1 可审计 / 可复现

- 意图、回报、风控拒绝、配置变更：结构化日志（`ts, actor, trace_id, client_order_id, payload_hash`）。  
- **权威设计：** [审计 / 风险日志](./audit-logging.md)（异步环缓冲、可配置类别、`tenant_id`、保留策略、热路径禁止项）。  
- 实验钉死 `engine_version` + `data_snapshot_id` + `code_hash` + 连续合约 `rule_id`。

### 14.2 安全

| 项 | 要求 |
|---|---|
| 密钥 | CTP 账号等禁止进 git |
| 网络 | Gateway 不对外；Monitor 默认本机或 mTLS |
| 权限 | 研究用户 ≠ 发单角色；**租户硬隔离**；行级 **`data_scope`**；前端按 **菜单/`permission`（本租户 `sys_role_menus`）** 藏按钮且服务端再鉴权；授权变更审计 |
| 用户策略代码 | 沙箱 Worker；导入白名单；不进 C++/Gateway；保存与运行全审计 |
| 供给链 | SBOM；CTP/采集库/AG Grid 等单独声明 |

### 14.3 多用户 / 多租户 / 组织隔离

Phase 1 默认单租户单用户（种子 `tenant-local` + 根部门 + `local-owner` + 菜单授权已在 schema rev4）；Phase 3 打开多 `actor`、租户/部门管理面、菜单权限管理面、`data_scope` 强制、实验 ACL、发单 RBAC 流程。表模型（`tenant_id` + `sys_depts` + `data_scope`）已具备。  
**自托管逻辑多租户**在范围内；**非**云上 SaaS 多租户商业运营。

### 14.4 许可证

源码 MIT-0；二进制附第三方通告（CTP 等）。前端若引入 AG Grid 商业版，与开源内核许可叙事分开。

---

## 15. 建议仓库布局

顶层目录按**功能**命名，不以实现语言缩写命名。C++ 计算与接入主体目录为 `platform/`（按产品主体命名，避免 `core` 这类泛称，也不用顶层 `engine/`，以免与内部因子模块 `engine/` 重名）：

| 目录 | 功能 | 实现语言（仅作说明） |
|---|---|---|
| `studio/` | 研究分析层：Python 包根（`studio.auth` 等，无 `mystabx/` 包裹） | Python |
| `platform/` | 因子引擎、回测、运行时、Gateway、IPC、catalog、bindings | C++ |
| `ui/` | 研究浏览与盯盘前端 | Vue 3 |
| `docs/` · `schemas/` · `data/` · `deploy/` · `examples/` · `tests/` | 已是功能名；`data/` 布局见 §8 | — |

`platform/` 内部子目录同样按功能划分（`engine/`、`backtest/`、`runtime/`、`gateway/` 等）。

```text
mystabx/
├── LICENSE
├── README.md
├── README.en.md
├── docs/
│   ├── product-design.md
│   ├── architecture.md
│   ├── database-design.md
│   ├── auth-security.md
│   ├── data-permission-intercept.md  # 行级 data_scope 拦截与缓存
│   ├── audit-logging.md              # 通用审计 / 交易风险日志（异步写）
│   ├── ctp-async-risks.md
│   └── cli-config.md              # C++ 工具 CLI11 / 配置约定
├── studio/                    # Python 包根（无 mystabx/ 包裹层）
│   ├── auth/                    # 身份与权限（用户侧 API）
│   ├── settings/                # 系统/用户设置（用户侧 API）
│   ├── data/
│   ├── factor/
│   ├── strategy/                # 策略基类与版本客户端
│   ├── experiment/
│   ├── backtest/
│   └── sim/
├── platform/
│   ├── CMakeLists.txt           # superbuild / 多 target
│   ├── engine/                  # 因子引擎（无 CTP）
│   ├── backtest/
│   ├── runtime/                 # 策略+风控+Monitor
│   ├── catalog/
│   ├── ipc/
│   ├── gateway/                 # 唯一链 CTP
│   │   └── third_party/ctp/     # 官方 SDK：include 可入库；lib/*.framework 默认本机放置（gitignore）
│   └── bindings/                # nanobind → studio._engine
├── schemas/                     # FlatBuffers 等
├── ui/                          # Vue 3 + Vite（本仓首期）
├── data/                        # 见 §8：history/factors/artifacts/platform.db/audit…
├── deploy/
├── examples/
│   ├── hello_factor/
│   └── sim_ping/
└── tests/
    ├── pit/
    ├── contracts/
    └── ui/                      # 可选：组件与性能冒烟
```

---

## 16. 构建与 CI 矩阵（目标）

| Job | 内容 |
|---|---|
| `platform-test` | `platform/` 中 engine/backtest/runtime（无 CTP）单测 + PIT |
| `studio-smoke` | 构建 `platform/bindings` + import + hello_factor |
| `gateway` | `platform/gateway` mock 必编；真 CTP 可选 runner |
| `ipc-contract` | schema 兼容 |
| `ui-build` | `ui` lint + build |
| `license-check` | 禁密钥进仓；第三方声明 |

---

## 17. 配置面（示意）

### 17.1 进程长期配置（TOML）

```toml
# config/sim.toml
[channel]
mode = "sim"
front_md = "tcp://..."
front_td = "tcp://..."

[ipc]
md_shm = "/mystabx/md"
control_uds = "/tmp/mystabx-control.sock"

[monitor]
bind = "127.0.0.1:8787"

[risk]
max_order_volume = 5
max_daily_loss = 50000
on_disconnect = "flatten_only"

[data]
root = "./data"
continuous_rule = "RULE_v1"
```

Live **双闸**（缺一不可，产品已决）：① 构建开关 `MYSTABX_ENABLE_LIVE`（开源默认关闭）；② 运行准入——受控文件 `allow_live=true` **并且**操作员显式确认（或独立 live 凭证，与仿真账号分离）。无准入时配置 `mode=live` 必须拒绝启动（A5）。默认始终为 `sim`。

### 17.2 工具 CLI 与环境变量（CLI11）

`sim.toml` 是 Runtime/Gateway **长期权威配置**；启动参数、运维覆盖与联调工具另遵循 [C++ CLI/配置约定](./cli-config.md)：

| 规则 | 说明 |
|---|---|
| 优先级 | **命令行 > `MYSTABX_*` 环境变量 > 代码默认**；工具侧可选 INI/`--config` 键不得无审计覆盖 Guardian 阈值 |
| 必填校验 | CLI11 `required()`；缺通道/配置路径等直接非 0 退出 |
| 帮助/版本 | `-h/--help`、`--help-all`、`-v/--version` 由库生成 |
| 退出码 | `CLI::ParseError` → `app.exit(e)`，供 `start.sh`/CI 判定 |
| 密钥 | CTP/工具口令只走 env 或 `data/secrets/`，**禁止**推荐 `--password` argv（进程列表暴露）；与 [认证与加密](./auth-security.md) 一致 |
| 依赖 | header-only CLI11；不把 Boost.Program_options / gflags 定为平台工具默认栈 |

远期可增加聚合 `mystabx`/`platform` CLI（`platform/cli` 或 `platform/tools`）；子命令风格（`query_*` / 可选 `buy|sell|cancel`）仍经 Runtime+Guardian，**不**把 mystabx 做成 ctporder 克隆。

---

## 18. 观测性与测试

- metrics：行情速率、队列深度、下单 RTT、风控拒绝、因子耗时、WS 客户端数。  
- 测试：算子因果、订单状态机、IPC 契约、PIT 回归、SimNow 验收、Gateway 被杀混沌、前端 F1–F4。

---

## 19. 分期与模块依赖

```mermaid
flowchart TD
  P0[P0 仓骨架+IDL+CMake+ui壳] --> P1A[P1 Catalog+Parquet]
  P0 --> P1B[P1 C++ Engine+绑定]
  P1A --> P1B
  P1B --> P1C[P1 回测 MVP]
  P1C --> P1D[P1 Vue 结果浏览]
  P0 --> P2A[P2 Gateway Mock]
  P2A --> P2B[P2 真 CTP SimNow]
  P1C --> P2C[P2 Runtime+Guardian+Monitor]
  P2B --> P2C
  P2C --> P2D[P2 Vue 盯盘+策略编辑回测]
  P2D --> P3[P3 机构化与性能加固]
```

---

## 20. 验收判据（架构级）

| ID | 判据 | 期望 |
|---|---|---|
| A1 | 停止所有 Python 与浏览器 | Gateway+Runtime 仍可撤单/只平 |
| A2 | CTP 回调线程抽样 | 无重计算/无磁盘 IO |
| A3 | 同快照重复计算因子 | 输出一致（定义容差） |
| A4 | 注入未来函数策略 | 回测拒绝或测例失败 |
| A5 | 无 live 准入时 `mode=live` | 拒绝启动 |
| A6 | 客户端尝试改风控阈值 | 无审计则不生效 |
| A7 | 部分历史文件缺失 | 缺口可见，不假连续 |
| A8 | 删除 gateway 目标 | engine 测试仍通过 |
| A9 | 实验未钉 `data_snapshot_id` | 回测/因子任务拒绝或警告为失败 |
| A10 | 无权限角色读他人 artifacts | API 拒绝；不仅前端藏入口 |
| A11 | 用户策略尝试 `subprocess`/`socket` | Worker 拒绝或杀任务并审计 |
| A12 | 策略回测未带 `data_snapshot_id` | 拒绝或失败（与 A9 一致） |
| A13 | 角色未授权某 `sys_menus.permission` | 对应 API 拒绝；软删 `sys_role_menus` 后旧会话不得继续越权（须重鉴权或短 TTL） |
| A14 | 鉴权/菜单展开查询 | 不得返回 `is_deleted=1` 的用户、角色、菜单或授权行 |
| A15 | CTP 多类回调并发注入 | 权威订单/持仓仅由 Runtime 单写者更新；无回调线程直接改仓；策略侧观测顺序由事件总线定义（可测） |
| A16 | 用户会话 `tenant_id=A` 请求租户 B 的用户/菜单/策略/订单 | API 拒绝或空结果；不得串读 |
| A17 | `data_scope=dept` 用户列实验/策略 | 不得返回其他部门 `owner_dept_id` 行（同租户） |
| F1–F4 | 见 §12.6 | 前端性能与隔离 |

---

## 21. 已决架构决策

与产品文档 §12–§13 对齐。下列事项**已拍板**，实现不得再并列备选栈。

| 议题 | 决策 | 理由 / 备注 |
|---|---|---|
| Python↔C++ 绑定 | 只采用 **nanobind** | 不与 pybind11 双轨，避免 FFI/CI/示例分裂 |
| 大表组件 | 默认 **vxe-table** | AG Grid 仅在使用方自备许可时替换 |
| 因子 DSL | 快路径 = 表达式 + 白名单 UDF | 任意 Python 只走策略/研究慢路径（§6.1b、§6.2） |
| 进程间热路径 | **SHM 环 + UDS 控制面**，FlatBuffers | 首期消息总线即此方案，不再待决 |
| 外部单机策略兼容 | **不**二进制兼容，**不**承诺外部单机/进程内 CTP 策略源码可直接跑 | 本仓多进程边界为准；见 §22 |
| 策略沙箱 | 独立进程 + rlimit | 容器加强为 Phase 3 可选项（R13） |
| IDL 格式 | FlatBuffers | 不并行引入 Cap’n Proto 作为第二热路径 |
| Runtime 线程模型 | 核心订单线程同步 + 队列；外围可异步；**吸收 CTP 多线程回调为有序事件**（R14） | 见 §9.2.1 / §9.5；备忘 [ctp-async-risks.md](./ctp-async-risks.md) |
| C++ 工具 CLI/配置 | **CLI11**（header-only）；CLI > env > 默认；口令禁止推荐 argv | 见 §17.2、[cli-config.md](./cli-config.md)；灵感来自外部工具实践，**非**产品对标 |
| 交易机操作系统 | 先 Linux/macOS 开发、Linux 部署优先 | Windows 非首期必达；工具链仍按 CLI11 跨平台可编 |
| 前端仓库 | 先本仓 `ui/`，不独立仓 | — |

---

## 22. 策略兼容与模块边界

**已决：** mystabx **不**对外部单机、进程内 CTP 策略提供二进制兼容，也**不**承诺其源码稍改即可运行。本平台是机构向、多进程（Gateway / Runtime / 研究沙箱分离）架构；铁律（单写者、回调零工作量、禁未来函数、风控不依赖不可信上层等）以本文 §1.2 与各模块边界为准。

| 能力 | 本仓落点 |
|---|---|
| CTP 回调入队 | `mystabx-gateway` |
| 订单路径 / 持仓资金单写者 | `platform/runtime` |
| Guardian 风控 | `platform/runtime` Guardian |
| 行情回放 / 回测 | `platform/backtest` |
| 研究编排与因子实验 | `studio` 包（`data` / `factor` 等）+ catalog |
| 研究与盯盘 UI | `ui/` Vue 3 SPA（经 Monitor API） |
| Python/前端不在交易依赖链 | R4 |

---

## 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.1.0 | 2026-12-07 | 首版（草案含 Rust 因子核心） |
| v0.2.0 | 2026-12-07 | 计算核心改为 C++；两语言；Gateway/引擎模块边界；新增 Vue 3 前端性能架构；废弃 Rust/PyO3/三语言表述 |
| v0.2.1 | 2026-12-07 | 仓库顶层目录改为按功能命名：`python/`→`research/`，`cpp/`→`core/`；`tests/frontend/`→`tests/ui/` |
| v0.2.2 | 2026-12-07 | 顶层 `core/`→`platform/`：按产品主体命名，避免 core 这类泛称；内部 `engine/` 等功能子目录不变 |
| v0.2.3 | 2026-12-07 | 去掉 `research/mystabx/` 包裹层，以 `research/` 为包根；按基础功能划分 `auth`/`settings`/`data`/`factor`/`experiment`/`backtest`/`sim` |
| v0.3.0 | 2026-12-07 | 新增 §8 数据存储与数据交互：分类、Parquet+SQLite+SHM 分层、目录、协议与权限边界；文档索引入口并入根 README |
| v0.3.1 | 2026-12-07 | 策略编辑与受控回测：`research.strategy`、Monaco、沙箱 Worker、R13；与 Notebook 并存 |
| v0.3.2 | 2026-12-07 | 与产品对齐：风险升为已决约束；绑定锁定 nanobind、默认 vxe-table、因子 DSL 分快慢路径、旧仓策略不兼容（仅概念映射） |
| v0.3.3 | 2026-12-07 | 同步 D7：`sys_*` 五表、菜单权限分配流、软删鉴权强制；交叉链接数据库设计；验收 A13/A14 |
| v0.3.4 | 2026-12-07 | 交叉链接认证与加密；schema rev3（口令哈希、PII 密文、refresh/密钥元数据表） |
| v0.3.5 | 2026-12-07 | 补充 CTP 原生异步多线程风险与有序事件总线（R14/§9.2.1/§9.5/A15）；链接 [ctp-async-risks.md](./ctp-async-risks.md) 与外部参考 URL |
| v0.3.6 | 2026-12-07 | 平台 C++ 工具采用 CLI11：§3.4 依赖、§4 工具 CLI 进程、§17.2 配置优先级/密钥/退出码；链接 [cli-config.md](./cli-config.md) |
| v0.3.7 | 2026-12-07 | 租户硬隔离 + 组织 `data_scope`；§8.7/`sys_tenants`/`sys_depts`；菜单 RBAC 按租户；验收 A16/A17；对齐 schema rev4 |
| v0.3.8 | 2026-12-07 | 交叉链接 [数据权限拦截](./data-permission-intercept.md)；§8.7 行级拦截摘要与仓布局入口 |
| v0.3.9 | 2026-12-07 | 交叉链接 [审计 / 风险日志](./audit-logging.md)；D8 异步写与热路径约束；文档同步原则注记 |
| v0.3.10 | 2026-12-07 | §2 链接根 README 分层架构总览 SVG（`docs/assets/architecture-overview.svg`） |
| v0.3.11 | 2026-12-07 | 移除 Stabx/simnow 等外部仓「只读参考」元叙述；§22 改为本仓策略兼容与模块边界 |
| v0.3.12 | 2026-12-07 | 补齐 studio 合同：前端路由/视图、Vite 代理与 API 客户端、settings 键 `studio_api_url`，以及架构图标签 |
| v0.3.13 | 2026-12-07 | §12.5 登录分栏与 AppShell 顶栏/侧栏目录约定；默认落地 `/workbench` |
| v0.3.14 | 2026-12-07 | Gateway `third_party/ctp`：官方 SDK 头文件入库、framework 本机放置；宏源仿真配置 example（不含 SimNow / 不含口令） |
| v0.3.15 | 2026-12-07 | §12.5 AppShell：Stabx 参考五分区顶栏 + 分区侧栏菜单；MYSTABX 字标顶栏居中；工作台无侧栏 |
| v0.3.16 | 2026-12-07 | §12.5 纠正：字标仅 Logo 槽内居中；左 Logo / 导航 / 右操作；收紧内容区内边距 |
| v0.3.17 | 2026-12-07 | CTP 接入目录改为 `platform/ctp-gateway`（非 CTP 的 runtime 名称不变） |
| v0.3.18 | 2026-12-07 | 可执行文件/目标改回 `mystabx-gateway`（目录保留 `platform/ctp-gateway`） |
| v0.3.19 | 2026-12-07 | §12.5：字标在 Logo 槽内加大；内容区 `6px`；侧栏贴边并去掉环境脚；工作台留空；系统管理接 studio 管理查询（用户/风控/设置/合规/压测） |
| v0.3.20 | 2026-12-07 | CTP 接入目录改回 `platform/gateway`；可执行文件仍为 `mystabx-gateway` |
| v0.3.21 | 2026-12-07 | §12.5：顶栏选中白底线与头像取字规则；用户管理分段筛选/提交查询、模式中文标签与紧凑表 |
| v0.3.22 | 2026-12-07 | §12.5：白色底线仅「工作台」选中；其它分区高亮无底线 |
| v0.3.23 | 2026-12-07 | §12.5：导航禁拖拽幽灵；用户/角色/审计接 vxe-table；绑定角色下拉；弹窗与浅色下拉美化 |
| v0.3.24 | 2026-12-07 | §12.5：角色/菜单/权限管理面读写 platform.db sys_*；`/v1/admin/{roles,menus,permissions}`；权限码挂菜单 |
| v0.3.25 | 2026-12-07 | §12.5：用户表模式字典映射；vxe 表头美化与行/标签/操作列进一步紧凑 |
