# mystabx 通用审计 / 风险日志架构

| 项 | 内容 |
|---|---|
| 文档版本 | v0.1.0 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | 设计稿；「必须 / 禁止」为可验收约束 |
| 配套文档 | [产品设计](./product-design.md) · [架构设计](./architecture.md) · [数据库设计](./database-design.md) · [认证与加密](./auth-security.md) · [数据权限拦截](./data-permission-intercept.md) · [CTP 异步风险备忘](./ctp-async-risks.md) |
| Schema | `audit_index`（`platform.db` rev4）+ 权威正文 `data/audit/*.jsonl` |

> 本文规定：**通用审计日志工具**如何以**非阻塞异步写路径**服务全栈（尤其交易过程风险日志），如何按**可配置类别**落地，以及与租户隔离、数据权限旁路审计、CTP 有序事件总线、FastAPI + C++ Gateway、SQLite→MySQL 的对齐方式。  
> **不**包含实现代码；Gateway **回调线程禁止**同步刷盘或同步写库（与 R2 一致）。

---

## 1. 目标与边界

### 1.1 目标

1. **通用审计工具**：同一契约覆盖认证、设置、策略、实验、catalog、系统运维，以及**交易 / 风控**事件。  
2. **交易过程风险优先**：Guardian 拒绝、熔断、流控、断线保护、越限意图等必须可检索、可按订单关联。  
3. **高性能**：热路径只做「构造轻量事件 + 入队」；落盘与索引在独立写线程 / 异步 worker。  
4. **可配置类别**：类别、子类型、最低严重级别、采样与开关由配置驱动；改配置可审计。  
5. **租户与关联完备**：事件带 `tenant_id`（允许预认证为空）、`trace_id`、`actor`；交易类必须能挂 `client_order_id`。

### 1.2 非目标

| 非目标 | 说明 |
|---|---|
| 首期强制 ELK / ClickHouse 集群 | 架构 D8 已决：JSONL + 可选 SQLite 索引；机构可外挂采集 |
| 用审计表替代订单权威流水 | 订单/成交权威仍是 Runtime 内存 + `orders`/`order_fills`；审计是事件叙事 |
| Gateway 内业务审计编排 | Gateway 只可打进程级 metrics/极少系统点；用户态审计在 Runtime / Monitor / FastAPI |
| 明文落密钥 / 口令 / PII | 与 [认证与加密](./auth-security.md) 一致；payload 只存哈希或脱敏摘要 |
| ORM 隐式「改一行自动审计」无显式调用点 | 禁止看不见的魔法审计；写路径须有明确 `audit.emit` |

### 1.3 与既有设计对齐

| 层 | 已决约束 | 本文落点 |
|---|---|---|
| 架构 D8 | 只追加；按时间/`trace_id`/`actor` 检索 | JSONL 权威流 + `audit_index` |
| 铁律 R2 / R14 | CTP 回调零工作量；Runtime 有序事件总线 | 审计入队不得反压回调；订单相关审计挂在有序消费之后或旁路队列 |
| 租户硬隔离 | 会话 / 任务绑定 `tenant_id` | 事件强制带租户（预认证除外）；查询强制租户谓词 |
| 数据权限 | 旁路命中须审计 | 类别 `auth` / `system` 记录 bypass；见 [数据权限拦截 §6](./data-permission-intercept.md#6-旁路bypass谨慎) |
| FastAPI + C++ | 研究 HTTP 面 + Runtime/Monitor | Python 与 C++ **同 schema 事件**；各进程本地队列，不经 Gateway 回写 |
| SQLite→MySQL | Phase 3 可选 | `audit_index` 随库迁移；JSONL 仍在文件系统 |

---

## 2. 逻辑模型

### 2.1 事件信封（逻辑字段）

每条审计事件（写入 JSONL 的一行）至少包含：

| 字段 | 类型 | 说明 |
|---|---|---|
| `event_id` | string | 全局唯一（UUID 或 ULID） |
| `event_time` | string | ISO-8601 UTC；事件发生时刻（非落盘时刻） |
| `ingest_ts` | string | 可选；写线程落盘时刻 |
| `tenant_id` | string \| null | 租户；预认证 / 平台启动类可空 |
| `actor` | string \| null | `user_id` 或系统主体（如 `runtime`、`catalog`、`gateway`） |
| `actor_type` | enum | `user` / `system` / `worker` |
| `trace_id` | string | 请求或交易链路关联（与 Principal/`Monitor` 一致） |
| `category` | string | 见 §3；配置白名单 |
| `action` | string | 稳定动词，如 `risk.reject`、`order.new`、`auth.bypass` |
| `severity` | enum | `debug` / `info` / `warn` / `error` / `critical` |
| `client_order_id` | string \| null | 交易关联键；贯穿意图→Guardian→回报 |
| `account_id` | string \| null | 可选；仿真/交易账户 |
| `strategy_id` | string \| null | 可选 |
| `resource_kind` / `resource_id` | string \| null | 非订单资源（设置键、策略 revision、实验等） |
| `outcome` | enum | `success` / `reject` / `error` / `info` |
| `payload_hash` | string \| null | 敏感/大体 payload 的哈希；正文可外置 |
| `payload` | object \| null | **脱敏**后的小摘要；禁止密钥明文 |
| `schema_version` | int | 事件信封版本 |

**必须：** `event_id`、`event_time`、`category`、`action`、`severity`、`trace_id`（系统启动类可合成固定前缀 trace）。  
**交易风险类必须：** 能填则填 `client_order_id`；Guardian 拒绝在尚未分配柜台号前也要用客户端订单号关联。

### 2.2 存储双平面

```text
emit() → 进程内有界队列 / 环
           │
           ▼
     异步写线程（batch）
           │
           ├─► data/audit/date=YYYY-MM-DD.jsonl   ← 权威、只追加
           └─► platform.db::audit_index          ← 检索索引（可延迟、可降级）
```

| 平面 | 角色 | 丢失语义 |
|---|---|---|
| JSONL | **权威正文** | 写线程 fsync 策略可配；进程崩溃可能丢队列内未刷事件（须 metrics） |
| `audit_index` | 检索加速 | 索引失败不得回滚已成功的 JSONL 行；可后台回补 |

与 [数据库设计](./database-design.md) 一致：`audit_index.jsonl_path` + `jsonl_offset` 指向文件位置。

---

## 3. 可配置类别（typed categories）

### 3.1 内置类别（与现行 DDL CHECK 对齐）

| category | 典型 action | 谁写 | 说明 |
|---|---|---|---|
| `order` | `order.intent` / `order.new` / `order.cancel` / `order.report` | Runtime | 订单路径叙事（非替代 `orders` 表） |
| `risk` | `risk.reject` / `risk.circuit_break` / `risk.flatten_only` / `risk.param_change` | Guardian / 配置面 | **交易过程风险日志（重点）** |
| `settings` | `settings.update` | Monitor / FastAPI | 系统或用户设置变更 |
| `auth` | `auth.login` / `auth.refresh` / `auth.deny` / `auth.bypass` | FastAPI / Monitor | 含数据权限旁路 |
| `strategy` | `strategy.save` / `strategy.run` / `strategy.kill` | FastAPI / Worker | 策略版本与沙箱生命周期 |
| `catalog` | `catalog.ingest` / `catalog.gap` | Catalog | 数据摄入与缺口 |
| `experiment` | `experiment.create` / `backtest.submit` | FastAPI / Worker | 实验与回测任务 |
| `system` | `system.start` / `system.disconnect` / `system.queue_drop` | Runtime / Gateway（极少） | 进程与链路 |

现行 `audit_index.category` CHECK 已包含上表八类。**新增类别**须：① 改 DDL / 迁移；② 改本文与配置白名单；③ 抬文档版本（功能变更同步文档原则）。

### 3.2 配置面（示意）

```toml
# config/audit.toml  —— 长期配置；变更写审计（category=settings 或 system）
[audit]
enabled = true
jsonl_dir = "data/audit"
index_enabled = true
queue_capacity = 65536
batch_max = 128
flush_interval_ms = 50
fsync = "batch"          # none | batch | each（each 仅合规加固，热路径慎用）
retention_days = 180
archive_dir = "data/audit/archive"

[audit.categories.order]
enabled = true
min_severity = "info"

[audit.categories.risk]
enabled = true
min_severity = "info"     # 禁止关掉 risk 的 warn+；见硬约束

[audit.categories.auth]
enabled = true
min_severity = "info"

# 可按环境关闭 debug 噪声
[audit.categories.system]
enabled = true
min_severity = "warn"
```

**硬约束：**

1. **`risk` 类别在 `severity >= warn` 时不得被配置静默丢弃**（可告警「配置非法」并回落到默认）。  
2. 类别开关变更本身必须产生一条审计（`settings`/`system`）。  
3. 采样（若有）只允许用于 `debug`/`info` 的高频 `order.report` 类；**拒绝 / 熔断 / 旁路禁止采样丢弃**。

---

## 4. 异步写路径（性能核心）

### 4.1 为什么不能同步写

| 热路径 | 若同步写盘/写库 | 违反 |
|---|---|---|
| CTP Md/Td 回调 | 阻塞回调 → 行情堆积 / 断线 | R2 |
| Runtime 订单单写者临界区 | 拉长锁 / 延迟状态机 | R1/R14 |
| SHM 行情消费 | 抖动放大 | 架构 §8.4.4 |
| FastAPI 请求尾部同步刷大量审计 | 拉高 P99 | 体验与背压 |

### 4.2 推荐结构

```mermaid
flowchart LR
  subgraph producers["生产者（禁止阻塞）"]
    RT[Runtime 订单线程]
    GR[Guardian]
    API[FastAPI / Monitor]
    CAT[Catalog]
  end

  subgraph q["有界 MPSC / 环形缓冲"]
    RB[AuditRing / 队列]
  end

  subgraph consumer["唯一写消费者"]
    W[AuditWriter]
    JL[(JSONL)]
    IX[(audit_index)]
  end

  RT -->|try_push| RB
  GR -->|try_push| RB
  API -->|try_push| RB
  CAT -->|try_push| RB
  RB --> W
  W --> JL
  W --> IX
```

| 组件 | 要求 |
|---|---|
| 队列 | 有界；`try_push` 非阻塞；满时策略见下 |
| 载荷 | 入队前完成序列化所需字段拷贝；禁止入队后还持有可变业务对象 |
| 写线程 | 单消费者；批量 `writev`/追加；可选批量 INSERT `audit_index` |
| 跨语言 | C++ Runtime 本地队列；FastAPI 本地 asyncio Queue 或线程队列；**不**要求跨进程共享同一环 |

### 4.3 队列满时策略

| 类别 / 严重级别 | 满队列时 |
|---|---|
| `risk` 且 `warn+` | **禁止静默丢**：可阻塞极短自旋/让写线程、或落到进程内「应急侧车文件」；打 metrics `audit_queue_critical_backpressure` |
| `order` 终态 / 拒绝 | 同 risk：优先保 |
| `auth.bypass` / 权限拒绝 | 同 risk：优先保 |
| 高频 `info`（如部分 report） | 可丢旧保新或丢新并打点 `audit_dropped` |
| Gateway 系统点 | 只 metrics；不要与业务审计抢同一环的关键容量 |

与 Gateway 行情队列类比：**交易关键审计禁止静默丢**（对齐架构「交易回报禁止静默丢」精神）。

### 4.4 与 CTP 有序事件总线的关系

```text
CTP 回调 → Gateway 入队 → IPC → Runtime 有序总线消费
                                      │
                                      ├─► 订单/持仓单写者（权威）
                                      ├─► Guardian 决策
                                      └─► audit.try_push（旁路队列，不在回调线程）
```

- **禁止**在 Gateway 回调里 `audit.emit` 同步落盘。  
- Runtime：**先**完成状态机必要更新，再 `try_push` 审计（或与状态更新同临界区只做入队指针），避免审计 IO 反向拖垮有序总线。  
- 订单关联：`client_order_id` 在意图进入 Guardian 时即应存在，并贯穿后续 `order.*` / `risk.*` 事件。

### 4.5 什么不要放进热路径

| 禁止在热路径做的事 | 原因 |
|---|---|
| `fsync` 每条事件 | 磁盘延迟污染下单 RTT |
| 同步 `INSERT`/`COMMIT` SQLite | 锁竞争；盘中订单权威不在 DB |
| 格式化巨大 JSON（全 Tick / 全持仓快照） | 分配与拷贝成本 |
| 同步 HTTP 上报到外部 SIEM | 网络抖动 |
| 在回调/订单线程里算部门闭包、读 JWT | 审计只消费已解析的 `tenant_id`/`actor`/`trace_id` |
| 记录明文密码、refresh、CTP 账号、PII 正文 | 安全；只记哈希或 `enc:` 信封元数据 |

**允许在热路径：** 填充固定大小/小对象事件 → `try_push` → 返回。

---

## 5. 租户、权限与查询

### 5.1 写入时的 `tenant_id`

| 来源 | 规则 |
|---|---|
| FastAPI / Monitor 用户请求 | 取自请求级 Principal；**禁止**信任 body 内租户 |
| strategy-worker | 任务创建时固化的 `tenant_id` |
| Runtime 落交易审计 | 账户/会话绑定的租户；内部系统任务不得抬权跨租户 |
| 预认证（登录失败等） | `tenant_id` 可空；`audit_index` 允许 NULL |

与 [数据权限拦截](./data-permission-intercept.md) 一致：旁路命中写 `auth.bypass`（或 `system`），字段含 `bypass_flags`、`path`、`trace_id`、`actor`。

### 5.2 查询时隔离

| 接口 | 强制 |
|---|---|
| `GET /v1/audit`（Monitor） | JWT → Principal → `tenant_id` 等值；再按 `data_scope` 决定能否看他部门 actor 的事件（产品默认：审计检索需 `risk_admin`/`owner` 或等价 permission） |
| 研究 API 审计只读 | 同契约；功能权限码如 `system:audit:read` |
| 跨租户 | **禁止**（运营旁路首期不做） |

行级细节：审计索引以 `tenant_id` + 时间为主；是否再按 `actor` 部门裁剪由 permission 决定，避免对 JSONL 全文做 N+1。列表走 `audit_index`，点开再按 `jsonl_path`/`offset` 读正文。

### 5.3 订单关联查询（合规 US6）

```text
给定 client_order_id
  → audit_index WHERE tenant_id=? AND client_order_id=?
  → 按 event_time 排序
  → 串联 risk.reject / order.* / system.disconnect …
  → 必要时 JOIN orders / order_fills（权威成交仍以流水表为准）
```

`trace_id` 用于同一次 UI/API 意图下的多事件（含无订单号的设置变更）。

---

## 6. 保留、归档与迁移

### 6.1 保留（retention）

| 项 | 建议默认 | 说明 |
|---|---|---|
| 热 JSONL | `retention_days = 180` | 按日文件；到期滚动 |
| 索引行 | 与 JSONL 同寿或略短 | 删文件前先删/归档对应 `audit_index` |
| 归档 | `data/audit/archive/` 或冷盘 | gzip/zstd 打包按月；manifest 记哈希 |
| 合规延长 | 配置上调；不得低于机构策略 | 开源默认 180 天可改 |

**删除策略：** 只追加存储不「改历史」；到期是**文件级归档/删除**，不是 UPDATE 正文。`audit_index.is_deleted` 仅用于检索侧隐藏，不篡改 JSONL。

### 6.2 SQLite → MySQL

- `audit_index` 表名/列名保持不变；类型按 [数据库设计 §5](./database-design.md#5-sqlite--mysql-类型映射与迁移步骤) 映射。  
- JSONL **不进**关系库；迁移后路径配置指向同一 `data/audit`（或对象存储挂载）。  
- 迁移窗口内冻结写或双写队列至切换完成；校验 `event_id` 唯一与抽样 `jsonl_offset`。

---

## 7. API 形态（实现暗示，非冻结代码）

### 7.1 逻辑接口

```text
audit.emit(event)           # 填充默认 ts/id；try_push；返回 Accepted / Dropped / Backpressure
audit.emit_risk(...)        # 语法糖：category=risk，强制 min 字段
audit.flush_for_test()      # 仅测试；生产热路径禁用
```

Python（FastAPI）与 C++（Runtime）各自实现，**共享字段字典与 `schema_version`**（可用 FlatBuffers/JSON schema 放在 `schemas/`）。

### 7.2 目录暗示

```text
platform/runtime/audit/     # C++ 环缓冲 + Writer + 配置
research/api/…/audit.py     # FastAPI 依赖注入 emit（读 Principal）
data/audit/date=*.jsonl
schemas/…                   # 事件信封 schema（实现期）
```

---

## 8. 分期

| 阶段 | 交付 |
|---|---|
| Phase 1 | 事件信封约定；FastAPI 同步落 JSONL 可接受（无交易热路径）；类别配置雏形 |
| Phase 2 | Runtime/Guardian **异步环 + Writer**；`risk`/`order` 全链路；`audit_index` 批量写入；Monitor `GET /v1/audit`；队列满策略与 metrics |
| Phase 3 | 保留/归档作业；与数据权限旁路审计打磨；可选外挂 SIEM shipper；MySQL 迁移演练 |

---

## 9. 验收判据

| ID | 判据 | 期望 |
|---|---|---|
| AUD-1 | Gateway 回调线程抽样 | 无同步审计 IO / 无同步 SQL |
| AUD-2 | Runtime 订单热路径 | `emit` 仅为内存入队；无 fsync |
| AUD-3 | Guardian 拒绝开仓 | 产生 `risk.reject`（或等价 action），含 `tenant_id`/`trace_id`/`client_order_id` |
| AUD-4 | 按 `client_order_id` 查询 | 可还原意图→风控→回报时间线（US6） |
| AUD-5 | 会话租户 A 查审计 | 不可见租户 B 索引行 |
| AUD-6 | 配置关闭 `risk` 的 warn+ | 拒绝生效或强制回落；不得静默丢弃 |
| AUD-7 | 队列满 + 临界 risk 事件 | 无「静默丢」；有 metrics / 应急路径 |
| AUD-8 | 数据权限旁路 | 有审计行（DPI-8 协同） |
| AUD-9 | payload | 无口令/refresh/CTP 账号明文 |
| AUD-10 | JSONL 与索引 | 索引失败不影响已追加 JSONL；可回补 |

---

## 10. Schema 草图（与现行 DDL 对齐）

权威 DDL 见 [`schemas/sql/platform_v1.sqlite.sql`](../schemas/sql/platform_v1.sqlite.sql) 中 `audit_index`。逻辑摘要：

```sql
-- 检索索引（正文在 data/audit/*.jsonl）
CREATE TABLE audit_index (
  id                TEXT NOT NULL PRIMARY KEY,
  tenant_id         TEXT,                 -- 预认证可空
  event_id          TEXT NOT NULL UNIQUE,
  event_time        TEXT NOT NULL,
  actor             TEXT,
  trace_id          TEXT,
  client_order_id   TEXT,
  category          TEXT NOT NULL,        -- order|risk|settings|auth|…
  action            TEXT NOT NULL,
  payload_hash      TEXT,
  jsonl_path        TEXT,
  jsonl_offset      INTEGER,
  is_deleted        INTEGER NOT NULL DEFAULT 0,
  deleted_at        TEXT,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id)
);
```

**可选演进（不在现行 DDL，实现期按需）：** `severity`、`account_id` 列进索引以加速筛选；或保持仅在 JSONL，索引侧用 `action` 前缀约定。新增列须迁移 + 文档同步。

JSONL 单行示例（示意）：

```json
{
  "schema_version": 1,
  "event_id": "…",
  "event_time": "2026-12-07T07:30:00.123Z",
  "tenant_id": "tenant-local",
  "actor": "user-…",
  "actor_type": "user",
  "trace_id": "…",
  "category": "risk",
  "action": "risk.reject",
  "severity": "warn",
  "client_order_id": "…",
  "outcome": "reject",
  "payload_hash": "sha256:…",
  "payload": {"rule": "max_order_volume", "limit": 5, "requested": 10}
}
```

---

## 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.1.0 | 2026-12-07 | 首版：通用审计工具、异步环/队列写路径、可配置类别、风险日志重点、租户与订单关联、保留策略、热路径禁止项；对齐 D8 / R2 / R14 / 数据权限旁路 / SQLite→MySQL |
