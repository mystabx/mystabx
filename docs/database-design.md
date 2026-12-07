# mystabx 数据库设计（platform.db）

| 项 | 内容 |
|---|---|
| 文档版本 | v0.3.0 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | schema revision 3；与 [架构 §8](./architecture.md) / [产品设计](./product-design.md) / [认证与加密](./auth-security.md) 对齐 |
| 权威库路径 | `data/platform/platform.db` |
| DDL | [`schemas/sql/platform_v1.sqlite.sql`](../schemas/sql/platform_v1.sqlite.sql) |
| `schema_migrations.version` | `3` |
| 远期关系库 | 架构 Phase 3 写「可选 Postgres」；本设计按 **可移植类型** 同时支持 **MySQL** 迁移（见 §5） |

> 行情 Tick/Bar、因子矩阵、回测大文件 **不进** 本库（Parquet / `data/artifacts`）。  
> 盘中订单/持仓/资金的权威在 Runtime 内存；本库落持久化流水与冷启动对账。

---

## 1. 范围与非目标

### 1.1 在库内（docs 已论证）

| 域 | 架构类别 | 表 |
|---|---|---|
| 身份 / RBAC / 菜单权限 | D7 | `sys_users`, `sys_roles`, `sys_user_roles`, `sys_menus`, `sys_role_menus` |
| 会话 refresh / 密钥元数据 | 认证 | `sys_refresh_tokens`, `sys_crypto_keys`（见 [认证与加密](./auth-security.md)） |
| 系统与用户设置 | D7 | `settings` |
| 合约目录 / 日历 / 连续合约规则 | D2 | `products`, `instruments`, `trading_calendars`, `trading_days`, `continuous_rules` |
| 数据快照与缺口元数据 | D1/D2 | `data_snapshots`, `data_snapshot_entries`, `data_gaps` |
| 策略版本 | §6.1b | `strategies`, `strategy_revisions` |
| 实验 / 回测任务 / 产物索引 | D4/D5 | `experiments`, `experiment_artifacts`, `backtest_jobs` |
| 账户与交易流水 | D6 | `trading_accounts`, `orders`, `order_fills`, `positions`, `account_balances` |
| 风控配置版本 | R5 | `risk_config_versions` |
| 审计检索索引 | D8 | `audit_index`（正文在 `data/audit/*.jsonl`） |
| 版本记账 | — | `schema_migrations` |

### 1.2 明确不进本库

| 数据 | 落点 | 原因 |
|---|---|---|
| 历史 Tick / K 线 / 盘口 | `data/history/**/*.parquet` | 扫描友好；禁塞进 SQLite BLOB |
| 盘中实时行情 | SHM + FlatBuffers | 热路径不经 DB |
| 因子大矩阵 | `data/factors/` | 列存；库内只留实验元数据 |
| 回测净值/明细大文件 | `data/artifacts/` | 库内只留 `experiment_artifacts` 索引 |
| CTP 账号 / 密钥 | 本地密钥文件 | 永不入库明文 |
| 自选股/自选合约 watchlist | — | **产品/架构未定义为独立能力**；首版不建表 |

### 1.3 Solo 与机构

- 种子数据含本地 `local-owner`（`is_local_owner=1`）及 `owner`/`researcher`/`trader` 角色。  
- 种子菜单含 Monitor / Research / System（含用户·角色·菜单管理）目录，并赋给 `owner`（及 System 子树给 `admin`）。  
- 实验 ACL、跨用户分享表留到 Phase 3；首版用 `owner_user_id` 即可升级。

---

## 2. 表一览（v1 / revision 2）

| 表名 | 主键 | 要点 |
|---|---|---|
| `schema_migrations` | `version` TEXT | 迁移版本号（当前 `3`） |
| `sys_users` | `id` TEXT | 用户；口令哈希 + PII 密文列；`is_local_owner` 标记 solo owner |
| `sys_roles` | `id` TEXT | `code` 业务键：owner/researcher/trader/risk_admin/admin |
| `sys_user_roles` | `(user_id, role_id)` | 用户↔角色；软删后复用同一主键需复活行 |
| `sys_menus` | `id` TEXT | 菜单树；`menu_type=directory\|menu\|button`；`permission` 权限码 |
| `sys_role_menus` | `(role_id, menu_id)` | 角色菜单授权（菜单权限分配） |
| `sys_refresh_tokens` | `id` TEXT | refresh **哈希**、过期与吊销（明文 refresh 不入库） |
| `sys_crypto_keys` | `id` TEXT | PII/其它密钥**元数据**；原始密钥字节永不入库 |
| `settings` | `id` TEXT | `scope=system\|user`；值存 `value_json` |
| `products` | `id` TEXT | 品种；`product_code` 业务键 |
| `instruments` | `id` TEXT | 合约；`instrument_id` 业务键（如 rb2501） |
| `trading_calendars` | `id` TEXT | 日历头 |
| `trading_days` | `id` TEXT | 交易日；`(calendar_id, trade_date)` 唯一 |
| `continuous_rules` | `id` TEXT | `rule_id` 版本化连续合约规则 |
| `data_snapshots` | `id` TEXT | `snapshot_id` = 实验钉死的快照 |
| `data_snapshot_entries` | `id` TEXT | manifest 条目（路径/校验和） |
| `data_gaps` | `id` TEXT | 缺口报告（R8） |
| `strategies` | `id` TEXT | 策略头；`latest_revision` |
| `strategy_revisions` | `id` TEXT | revision + `code_hash` + 正文或路径 |
| `experiments` | `id` TEXT | 因子/回测实验元数据 |
| `experiment_artifacts` | `id` TEXT | 产物相对路径索引 |
| `backtest_jobs` | `id` TEXT | 绑定 strategy@revision + snapshot |
| `trading_accounts` | `id` TEXT | sim/live/backtest 账户 |
| `orders` | `id` TEXT | `client_order_id` 全局唯一 |
| `order_fills` | `id` TEXT | 成交明细 |
| `positions` | `id` TEXT | 当前持仓快照（按账户+合约唯一） |
| `account_balances` | `id` TEXT | 当前资金快照 |
| `risk_config_versions` | `id` TEXT | 风控参数版本（变更须审计） |
| `audit_index` | `id` TEXT | JSONL 审计的检索索引 |

**合计：29 张表**（含 `schema_migrations`）。

**旧名 → 新名（rev2）：** `users`→`sys_users`，`roles`→`sys_roles`，`user_roles`→`sys_user_roles`；新增 `sys_menus`、`sys_role_menus`。

**rev3：** `sys_users` 增加认证与 PII 列；新增 `sys_refresh_tokens`、`sys_crypto_keys`。细则见 [认证与加密](./auth-security.md)。

### 2.1 `sys_users` 认证与 PII 列（rev3）

| 列 | 静态形态 | 说明 |
|---|---|---|
| `username` | 明文 | 登录键；部分唯一（`is_deleted=0`） |
| `password_hash` | Argon2id PHC 串或 NULL | **单向哈希**；NULL=尚未设密（solo 首设） |
| `password_algo` | `argon2id` 或 NULL | 与 hash 同有同无 |
| `password_updated_at` | ISO-8601 或 NULL | |
| `display_name` | **密文信封**或 NULL | 展示名按 PII 字段级加密，不是明文 |
| `email_enc` | 密文信封或 NULL | 可选邮箱 |
| `phone_enc` | 密文信封或 NULL | 可选手机 |

密文信封格式：`enc:v1:<key_id>:<base64url(nonce||ciphertext||tag)>`（AES-256-GCM）。  
主密钥在 `data/secrets/` 或环境变量，**不**进本库（见认证文档 §5）。

---

## 3. 关键设计约定

### 3.1 标识符

- 行级主键：`id` **TEXT**（UUID 或应用生成的不透明串）。**不**依赖 SQLite `AUTOINCREMENT` 作为跨库业务 ID。  
- 业务键另列并 `UNIQUE`：`instrument_id`、`snapshot_id`、`client_order_id`、`strategy_id` 等。  
- FK 优先引用业务键（与 Monitor/研究 API 对外 ID 一致），或引用 `id`；DDL 中已写明。  
- 身份 / RBAC / 菜单相关表统一 **`sys_` 前缀**。

### 3.2 类型（SQLite 落地）

| 逻辑类型 | SQLite | 说明 |
|---|---|---|
| 字符串 / 枚举 | `TEXT` + `CHECK` | 枚举在应用层再校验一次 |
| 布尔 | `INTEGER` `0/1` + `CHECK` | 禁止 SQLite 亲和的随意真值 |
| 时间戳 | `TEXT` ISO-8601 UTC（`...Z`） | 可排序；避免各库 DATETIME 语义差 |
| 日历日 | `TEXT` `YYYY-MM-DD` | |
| 价格/金额/手续费 | `TEXT` 十进制字符串 | 避免浮点；迁移后可改为 `DECIMAL(p,s)` |
| JSON | `TEXT` | 合法 JSON 文档；迁移 MySQL 可用 `JSON` |
| 计数 / 手数 | `INTEGER` | |

### 3.3 逻辑删除（软删）

除 `schema_migrations` 外，**全部业务表**带：

| 列 | SQLite | MySQL 建议 | 说明 |
|---|---|---|---|
| `is_deleted` | `INTEGER NOT NULL DEFAULT 0` + `CHECK (0/1)` | `TINYINT(1) NOT NULL DEFAULT 0` | 查询默认加 `is_deleted = 0` |
| `deleted_at` | `TEXT` NULL（ISO-8601 UTC） | `DATETIME(3)` NULL 或 `VARCHAR(32)` | 删除时刻；未删为 NULL |

**唯一索引与软删：**

1. **非 FK 父键**（可在软删后复用同名）：用部分唯一索引，例如 `sys_users.username`、`sys_roles.code`、`sys_menus.code`、`settings` 的 key：  
   `CREATE UNIQUE INDEX ... ON ...(col) WHERE is_deleted = 0`。  
2. **FK 父业务键**（被其他表 `REFERENCES`）：SQLite 要求父列有真正的 `UNIQUE`/`PK`（部分索引不满足 FK），因此保持 **硬 UNIQUE**。软删行仍占用业务键；若需同键再建，应先复活（`is_deleted=0`）或改键/物理清理。  
3. **复合主键连接表**（`sys_user_roles`、`sys_role_menus`）：软删后同一 `(a,b)` 仍占主键；重新授权 = 复活该行，而非再 INSERT。

应用层列表/鉴权查询一律过滤 `is_deleted = 0`（含角色菜单展开）。

### 3.4 权威与写入者

| 数据 | 权威写者 | 备注 |
|---|---|---|
| catalog / snapshot / gap | `platform/catalog`（受控） | 经校验后写 |
| settings / RBAC / menus | `platform`（Monitor 等） | `research.*` 仅客户端 |
| strategy / experiment 元数据 | `platform` 经鉴权 API | Worker 不可绕过 |
| orders / fills / positions / balances | **Runtime 单写者** | 盘中内存为准，异步/收盘落库 |
| risk_config_versions | Guardian 配置面 | 无审计不生效（R5） |
| audit_index | Runtime / Monitor / Catalog | JSONL 先追加，再可选建索引 |

### 3.5 与文件布局的关系

```text
data/
  platform/platform.db          ← 本 schema
  history/.../*.parquet         ← 由 data_snapshot_entries 索引
  manifests/snapshot_<id>.json
  artifacts/...                 ← experiment_artifacts / strategy code_path
  factors/...
  audit/date=YYYY-MM-DD.jsonl   ← audit_index.jsonl_path
```

---

## 4. 应用方式（本地）

```bash
mkdir -p data/platform
sqlite3 data/platform/platform.db < schemas/sql/platform_v1.sqlite.sql
```

`PRAGMA foreign_keys = ON` 已写入脚本；连接方长期会话仍应显式打开外键。

首期 **不** 引入 Alembic/SQLAlchemy：当前研究栈为 FastAPI + 轻量客户端，C++ catalog/runtime 将直接（或经薄封装）使用 SQL。迁移工具可在实现期再选，版本以 `schema_migrations` 为准。

新鲜安装应得到 `schema_migrations.version = '3'`。若已有 revision `1`/`2` 库，需按实现期迁移脚本改名/加列（本仓库仍以整库 DDL 为权威；非增量 patch）。

---

## 5. SQLite → MySQL 类型映射与迁移步骤

> 架构 Phase 3 写可选 Postgres；若运维标准是 MySQL，本映射同样适用。Postgres 仅需把下表 MySQL 列换成对应类型（`BOOLEAN`、`TIMESTAMPTZ`、`JSONB` 等）。

### 5.1 类型映射

| 逻辑 | SQLite（现行） | MySQL 建议 |
|---|---|---|
| 主键 / UUID | `TEXT` | `CHAR(36)` 或 `VARCHAR(64)` |
| 业务字符串 | `TEXT` | `VARCHAR(n)`（按列定长）或 `TEXT` |
| 布尔 / `is_deleted` | `INTEGER` 0/1 | `TINYINT(1)` |
| 时间戳 / `deleted_at` | `TEXT` ISO-8601 | `DATETIME(3)`（存 UTC）或 `VARCHAR(32)` 保持字符串 |
| 日期 | `TEXT` | `DATE` |
| 十进制价量 | `TEXT` | `DECIMAL(20,8)`（按品种精度再收紧） |
| JSON | `TEXT` | `JSON` |
| 整数 | `INTEGER` | `BIGINT`（手数可用 `INT`） |
| 自增 | **不使用**业务自增 | 若个别代理键需要：`BIGINT AUTO_INCREMENT`，与 TEXT 业务键并存 |

**注意：**

- SQLite `INTEGER PRIMARY KEY` 会别名 `rowid`；本 v1 **全部显式 TEXT PK**，避免迁移时语义变化。  
- `settings` 与 `sys_*` 非 FK 键使用**部分唯一索引**（`WHERE is_deleted = 0`）。MySQL 8 无原生 partial unique：可用生成列（如 `active_username = IF(is_deleted=0, username, NULL)` + `UNIQUE(active_username)`，依赖 InnoDB 多 NULL 不冲突），或软删后改写业务键。  
- FK 父业务键在两边均保持硬 `UNIQUE`，与软删共存时占用键空间（见 §3.3）。  
- 布尔/枚举的 `CHECK`：MySQL 8.0.16+ 强制 CHECK；更早版本靠应用层。  
- 外键：InnoDB 下开启；导数据时建议先关 FK 检查再按依赖序导入。

### 5.2 迁移步骤（简述）

1. 冻结写路径或进入维护窗；确认 `schema_migrations.version = '3'`。  
2. 按 §5.1 生成 MySQL DDL（可由同结构脚本改类型；保持表名/列名不变）。  
3. 导出 SQLite → CSV/JSONL（或 `sqlite3 .dump` 后改写类型）。**PII 密文列与 `password_hash` 原样搬迁**；主密钥单独在新主机注入（见 [认证与加密 §5.4](./auth-security.md)）。  
4. MySQL 建库建表 → 按 FK 依赖序导入 → 校验行数与抽样业务键。  
5. 切换 `platform` 连接串；跑 Monitor/研究 API 冒烟（登录、刷新、读本人 PII、下仿真单、查实验、菜单鉴权）。  
6. 保留 SQLite 文件只读归档一段时间。

双写期非首期目标；一次性切换即可。

---

## 6. 后续演进（不在现行 DDL）

| 项 | 说明 |
|---|---|
| 独立 `sys_permissions` | 若按钮/API 权限需与菜单树解耦，可再拆表；现用 `sys_menus.permission` + `sys_role_menus` |
| 邮箱盲索引 | 若需按邮箱查找：另加 HMAC 盲索引列；首期不做 |
| 实验 ACL | Phase 3 多用户：`experiment_acl(experiment_id, grantee, perm)` |
| 持仓/资金历史 | 若需时点回放：`position_snapshots` / `balance_snapshots` |
| Postgres | 与 MySQL 类似的类型替换；优先 `TIMESTAMPTZ` + `JSONB` |
| ORM 迁移工具 | 实现量上来后再引入；仍以本 DDL 与 `schema_migrations` 为源 |

---

## 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.1.0 | 2026-12-07 | 首版：platform.db 表设计 + SQLite DDL + MySQL 迁移说明 |
| v0.2.0 | 2026-12-07 | `sys_` RBAC 重命名；新增 `sys_menus`/`sys_role_menus`；全业务表软删；`schema_migrations`→`2` |
| v0.3.0 | 2026-12-07 | rev3：口令哈希与 PII 密文列；`sys_refresh_tokens` / `sys_crypto_keys`；对齐认证文档 |
