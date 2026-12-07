# mystabx 数据库设计（platform.db）

| 项 | 内容 |
|---|---|
| 文档版本 | v0.5.0 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | schema revision **5**；与 [架构](./architecture.md) / [产品设计](./product-design.md) 对齐 |
| 权威库路径 | `data/platform/platform.db` |
| DDL | [`schemas/sql/platform_v1.sqlite.sql`](../schemas/sql/platform_v1.sqlite.sql) |
| `schema_migrations.version` | `5` |

> 行情 Tick/Bar、因子矩阵、回测大文件 **不进** 本库（Parquet / `data/artifacts`）。  
> 盘中订单/持仓/资金的权威在 Runtime 内存；本库落持久化流水与冷启动对账。  
> **无多用户 / RBAC / 租户表。**

---

## 1. 范围与非目标

### 1.1 在库内

| 域 | 表 |
|---|---|
| 本地设置 | `settings`（仅 `scope=system`） |
| 合约目录 / 日历 / 连续合约规则 | `products`, `instruments`, `trading_calendars`, `trading_days`, `continuous_rules` |
| 数据快照与缺口元数据 | `data_snapshots`, `data_snapshot_entries`, `data_gaps` |
| 策略版本 | `strategies`, `strategy_revisions` |
| 实验 / 回测任务 / 产物索引 | `experiments`, `experiment_artifacts`, `backtest_jobs` |
| 账户与交易流水 | `trading_accounts`, `orders`, `order_fills`, `positions`, `account_balances` |
| 风控配置版本 | `risk_config_versions` |
| 操作审计检索索引 | `audit_index`（正文在 `data/audit/*.jsonl`） |
| 版本记账 | `schema_migrations` |

### 1.2 明确不进本库 / 已移除

| 项 | 说明 |
|---|---|
| `sys_tenants` / `sys_depts` / `sys_users` / `sys_roles` / `sys_user_roles` / `sys_menus` / `sys_role_menus` / `sys_role_depts` | 用户权限模型已取消 |
| `sys_refresh_tokens` / `sys_crypto_keys` | 登录与 PII 信封已取消 |
| 行情热路径 | Parquet / SHM |
| 用户口令哈希 | 无应用内登录 |

### 1.3 相对 rev4 的破坏性变更

- 删除全部 `sys_*` 身份与租户表及种子。  
- `settings` 去掉 `tenant_id` / `owner_user_id`；仅系统键。  
- 业务表去掉 `tenant_id` 与用户外键。  
- `audit_index.category` 不再包含 `auth`。  
- **不提供** rev4→rev5 自动迁移：本地库请重建。

---

## 2. 约定

- 主键多为应用生成的 TEXT。  
- 时间戳：ISO-8601 TEXT。  
- 金额 / 价格 / 手数：十进制字符串。  
- 软删：`is_deleted` + `deleted_at`；列表默认 `is_deleted=0`。  
- 布尔：INTEGER 0/1。

---

## 3. 表摘要

详见 DDL。要点：

- `backtest_jobs.data_snapshot_id` **非空**（与架构「缺快照拒绝」一致）。  
- `orders.client_order_id` 唯一；成交挂订单。  
- `risk_config_versions` 可标记 `is_active`；Guardian 只读受控面。  
- `audit_index.actor` 为本地操作者标签或进程名，**不是**用户 FK。

---

## 4. 种子

- `settings`：`monitor_bind`、`default_mode=sim`。  
- `trading_calendars`：`CN_FUTURES`。  
- `schema_migrations`：`5`。

---

## 5. 远期关系库

类型保持可移植（显式 PK、TEXT 时间、JSON-as-TEXT）。若迁 MySQL/Postgres，仍 **不** 借机恢复多租户 ACL，除非产品文档显式重启该主题。

---

## 6. 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.5.0 | 2026-12-07 | schema rev5：单操作者；删除 RBAC/租户 |
| v0.4.x | 2026-12-07 | rev4 机构租户 + RBAC（废止） |
