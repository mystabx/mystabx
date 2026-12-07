# mystabx 数据库设计（platform.db）

| 项 | 内容 |
|---|---|
| 文档版本 | v0.4.4 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | schema revision 4；与 [架构 §8](./architecture.md) / [产品设计](./product-design.md) / [认证与加密](./auth-security.md) / [数据权限拦截](./data-permission-intercept.md) / [审计 / 风险日志](./audit-logging.md) 对齐 |
| 权威库路径 | `data/platform/platform.db` |
| DDL | [`schemas/sql/platform_v1.sqlite.sql`](../schemas/sql/platform_v1.sqlite.sql) |
| `schema_migrations.version` | `4` |
| 远期关系库 | 架构 Phase 3 写「可选 Postgres」；本设计按 **可移植类型** 同时支持 **MySQL** 迁移（见 §5） |

> 行情 Tick/Bar、因子矩阵、回测大文件 **不进** 本库（Parquet / `data/artifacts`）。  
> 盘中订单/持仓/资金的权威在 Runtime 内存；本库落持久化流水与冷启动对账。

---

## 1. 范围与非目标

### 1.1 在库内（docs 已论证）

| 域 | 架构类别 | 表 |
|---|---|---|
| 租户 | D7 | `sys_tenants` |
| 组织 / 部门树 | D7 | `sys_depts`（统一组织树；产品口径的 org/dept） |
| 身份 / RBAC / 菜单权限 | D7 | `sys_users`, `sys_roles`, `sys_user_roles`, `sys_menus`, `sys_role_menus` |
| 数据范围（部门隔离） | D7 | `sys_roles.data_scope` / `sys_users.data_scope` + `sys_role_depts`（custom） |
| 会话 refresh / 密钥元数据 | 认证 | `sys_refresh_tokens`, `sys_crypto_keys`（见 [认证与加密](./auth-security.md)） |
| 系统与用户设置 | D7 | `settings`（按租户） |
| 合约目录 / 日历 / 连续合约规则 | D2 | `products`, `instruments`, `trading_calendars`, `trading_days`, `continuous_rules`（**共享参考数据**，无 `tenant_id`） |
| 数据快照与缺口元数据 | D1/D2 | `data_snapshots`, `data_snapshot_entries`, `data_gaps`（共享目录侧） |
| 策略版本 | §6.1b | `strategies`, `strategy_revisions`（租户拥有） |
| 实验 / 回测任务 / 产物索引 | D4/D5 | `experiments`, `experiment_artifacts`, `backtest_jobs` |
| 账户与交易流水 | D6 | `trading_accounts`, `orders`, `order_fills`, `positions`, `account_balances` |
| 风控配置版本 | R5 | `risk_config_versions`（按租户） |
| 审计检索索引 | D8 | `audit_index`（正文在 `data/audit/*.jsonl`；写路径与类别见 [审计 / 风险日志](./audit-logging.md)） |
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

### 1.3 Solo 与机构 / 租户

- 种子含本地租户 `local`（`tenant-local`）、根部门 `ROOT`、`local-owner`（`is_local_owner=1`）及 `owner`/`analyst`/`trader` 角色。  
- 种子菜单含 Monitor / Studio / System（用户·角色·菜单·部门·租户），并赋给 `owner`（及 System 子树给 `admin`）。  
- 工作区设置 JSON 键为 **`studio_api_url`**（由 `research_api_url` 更名）。已有本地 `platform.db` 不会自动改写该键：请更新 `settings.value_json`，或按本仓种子重新灌库。
- **自托管多租户**（多法人/多部署单元在同一 `platform.db` 内用 `tenant_id` 隔离）在 schema 内；**云上 SaaS 商业运营**仍是产品非目标。  
- 实验 ACL、跨用户分享表留到 Phase 3；首版用 `owner_user_id` + `data_scope` 即可升级。

---

## 2. 表一览（v1 / revision 4）

| 表名 | 主键 | 要点 |
|---|---|---|
| `schema_migrations` | `version` TEXT | 迁移版本号（当前 `4`） |
| `sys_tenants` | `id` TEXT | 租户；`code` 业务键部分唯一 |
| `sys_depts` | `id` TEXT | 租户内组织/部门树；`parent_id`；`(tenant_id, code)` 部分唯一 |
| `sys_users` | `id` TEXT | 用户；`tenant_id` + `dept_id`；口令哈希 + PII；可选 `data_scope` 收紧 |
| `sys_roles` | `id` TEXT | 角色；租户内 `code`；**`data_scope`** 驱动行级过滤 |
| `sys_user_roles` | `(user_id, role_id)` | 用户↔角色；软删后复用同一主键需复活行 |
| `sys_menus` | `id` TEXT | **租户内**菜单树；`menu_type`；`permission` |
| `sys_role_menus` | `(role_id, menu_id)` | 角色菜单授权（菜单权限按租户角色隔离） |
| `sys_role_depts` | `(role_id, dept_id)` | `data_scope=custom` 时的部门白名单 |
| `sys_refresh_tokens` | `id` TEXT | refresh **哈希**；带 `tenant_id` |
| `sys_crypto_keys` | `id` TEXT | PII/其它密钥**元数据**（平台级，无 `tenant_id`） |
| `settings` | `id` TEXT | `scope=system\|user`；按 `tenant_id` |
| `products` | `id` TEXT | 品种；共享；`product_code` 业务键 |
| `instruments` | `id` TEXT | 合约；共享 |
| `trading_calendars` | `id` TEXT | 日历头；共享 |
| `trading_days` | `id` TEXT | 交易日；共享 |
| `continuous_rules` | `id` TEXT | 连续合约规则；共享 |
| `data_snapshots` | `id` TEXT | 快照元数据；共享目录侧 |
| `data_snapshot_entries` | `id` TEXT | manifest 条目 |
| `data_gaps` | `id` TEXT | 缺口报告（R8） |
| `strategies` | `id` TEXT | 策略头；`tenant_id` + `owner_dept_id` |
| `strategy_revisions` | `id` TEXT | revision + `code_hash` |
| `experiments` | `id` TEXT | 实验元数据；租户拥有 |
| `experiment_artifacts` | `id` TEXT | 产物相对路径索引 |
| `backtest_jobs` | `id` TEXT | 回测任务；`tenant_id` |
| `trading_accounts` | `id` TEXT | 账户；租户拥有 |
| `orders` | `id` TEXT | 委托；`tenant_id`；`client_order_id` 全局唯一 |
| `order_fills` | `id` TEXT | 成交；`tenant_id` |
| `positions` | `id` TEXT | 持仓快照；`tenant_id` |
| `account_balances` | `id` TEXT | 资金快照；`tenant_id` |
| `risk_config_versions` | `id` TEXT | 风控版本；`(tenant_id, version)` 唯一 |
| `audit_index` | `id` TEXT | 审计索引；`tenant_id` 可空（预认证事件） |

**合计：32 张表**（含 `schema_migrations`）。

**旧名 → 新名（rev2）：** `users`→`sys_users`，`roles`→`sys_roles`，`user_roles`→`sys_user_roles`；新增 `sys_menus`、`sys_role_menus`。

**rev3：** `sys_users` 增加认证与 PII 列；新增 `sys_refresh_tokens`、`sys_crypto_keys`。细则见 [认证与加密](./auth-security.md)。

**rev4：** `sys_tenants`、`sys_depts`、`sys_role_depts`；RBAC/菜单/设置/策略/实验/交易流水等租户拥有表加 `tenant_id`；角色/用户 `data_scope`；组织树部门隔离。

### 2.1 `sys_users` 认证与 PII 列（rev3，rev4 仍适用）

| 列 | 静态形态 | 说明 |
|---|---|---|
| `username` | 明文 | 登录键；**租户内**部分唯一（`is_deleted=0`） |
| `password_hash` | Argon2id PHC 串或 NULL | **单向哈希**；NULL=尚未设密（solo 首设） |
| `password_algo` | `argon2id` 或 NULL | 与 hash 同有同无 |
| `password_updated_at` | ISO-8601 或 NULL | |
| `display_name` | **密文信封**或 NULL | 展示名按 PII 字段级加密，不是明文 |
| `email_enc` | 密文信封或 NULL | 可选邮箱 |
| `phone_enc` | 密文信封或 NULL | 可选手机 |
| `tenant_id` | TEXT FK | 所属租户（rev4） |
| `dept_id` | TEXT FK 或 NULL | 主属部门（rev4） |
| `data_scope` | 枚举或 NULL | NULL=继承角色；非空则**进一步收紧**（rev4） |

密文信封格式：`enc:v1:<key_id>:<base64url(nonce||ciphertext||tag)>`（AES-256-GCM）。  
主密钥在 `data/secrets/` 或环境变量，**不**进本库（见认证文档 §5）。

### 2.2 租户隔离与 `data_scope`（rev4）

**层 1 — 租户（硬边界）**

- 会话绑定 `tenant_id`；所有租户拥有表的读/写默认 `tenant_id = 当前租户`。  
- `sys_roles` / `sys_menus` / `sys_role_menus` 均落在租户内 → **菜单权限按租户隔离**（角色勾选菜单不能跨租户）。  
- 合约目录等共享表无 `tenant_id`，全租户只读同一市场元数据。

**层 2 — 组织/部门（软边界，租户内）**

| `data_scope` | 含义 |
|---|---|
| `all` | 本租户全部行 |
| `dept_and_children` | 用户主部门及其子树 |
| `dept` | 仅用户主部门 |
| `self` | 仅 `owner_user_id = 本人`（或等价 actor） |
| `custom` | 仅 `sys_role_depts` 列出的部门（及实现层是否含子树由产品约定；默认**不含**自动子树，需显式勾选） |

有效范围：先取用户各角色 `data_scope` 的**并集**（最宽），若 `sys_users.data_scope` 非空则再与之取**更紧**的一方。  
列表/鉴权查询一律同时过滤 `is_deleted = 0` 与租户/部门谓词。

```text
请求 → 解析 JWT/会话 (tenant_id, user_id, dept_id, roles)
     → 强制 tenant_id 谓词
     → 展开 role → menus/permission（本租户）
     → 按 data_scope 生成部门/本人行过滤
     → platform API 执行
```

**拦截与性能（权威细则）：** 请求级 Principal、API 层功能权限 vs 查询层行过滤器、部门闭包缓存、索引谓词形状、TTL/组织变更失效、默认拒绝与管理旁路 → 见 [数据权限拦截](./data-permission-intercept.md)。本文件只定列与 `data_scope` 枚举语义，不重复缓存实现。

---

## 3. 关键设计约定

### 3.1 标识符

- 行级主键：`id` **TEXT**（UUID 或应用生成的不透明串）。**不**依赖 SQLite `AUTOINCREMENT` 作为跨库业务 ID。  
- 业务键另列并 `UNIQUE`：`instrument_id`、`snapshot_id`、`client_order_id`、`strategy_id` 等（全局不透明 ID 仍硬唯一）。  
- FK 优先引用业务键（与 Monitor / Studio API 对外 ID 一致），或引用 `id`；DDL 中已写明。  
- 身份 / RBAC / 菜单 / 租户 / 部门相关表统一 **`sys_` 前缀**。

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

1. **非 FK 父键**（可在软删后复用同名）：用部分唯一索引，例如 `sys_tenants.code`、`(tenant_id, username)`、`(tenant_id, role code)`、`(tenant_id, menu code)`、`(tenant_id, dept code)`、settings key：  
   `CREATE UNIQUE INDEX ... ON ...(cols) WHERE is_deleted = 0`。  
2. **FK 父业务键**（被其他表 `REFERENCES`）：SQLite 要求父列有真正的 `UNIQUE`/`PK`（部分索引不满足 FK），因此保持 **硬 UNIQUE**。软删行仍占用业务键；若需同键再建，应先复活（`is_deleted=0`）或改键/物理清理。  
3. **复合主键连接表**（`sys_user_roles`、`sys_role_menus`、`sys_role_depts`）：软删后同一 `(a,b)` 仍占主键；重新授权 = 复活该行，而非再 INSERT。

应用层列表/鉴权查询一律过滤 `is_deleted = 0`（含角色菜单与部门白名单展开）。

### 3.4 权威与写入者

| 数据 | 权威写者 | 备注 |
|---|---|---|
| catalog / snapshot / gap | `platform/catalog`（受控） | 经校验后写；共享元数据 |
| tenants / depts / RBAC / menus | `platform`（Monitor 等） | `studio.*` 仅客户端；写须审计 |
| strategy / experiment 元数据 | `platform` 经鉴权 API | Worker 不可绕过；带 `tenant_id` |
| orders / fills / positions / balances | **Runtime 单写者** | 盘中内存为准；落库带会话 `tenant_id` |
| risk_config_versions | Guardian 配置面 | 无审计不生效（R5）；按租户版本 |
| audit_index | Runtime / Monitor / Catalog / FastAPI（异步 Writer） | JSONL 先追加，再批量建索引；热路径禁止同步写；见 [audit-logging.md](./audit-logging.md) |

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

新鲜安装应得到 `schema_migrations.version = '4'`。若已有 revision `1`/`2`/`3` 库，需按实现期迁移脚本加租户/部门列并回填默认 `tenant-local`（本仓库仍以整库 DDL 为权威；非增量 patch）。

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
- `settings` 与 `sys_*` 非 FK 键使用**部分唯一索引**（`WHERE is_deleted = 0`）。MySQL 8 无原生 partial unique：可用生成列（如 `active_username = IF(is_deleted=0, username, NULL)` + `UNIQUE(tenant_id, active_username)`，依赖 InnoDB 多 NULL 不冲突），或软删后改写业务键。  
- FK 父业务键在两边均保持硬 `UNIQUE`，与软删共存时占用键空间（见 §3.3）。  
- 布尔/枚举的 `CHECK`：MySQL 8.0.16+ 强制 CHECK；更早版本靠应用层。  
- 外键：InnoDB 下开启；导数据时建议先关 FK 检查再按依赖序导入。  
- `tenant_id` / `dept_id` 在 MySQL 侧建议建普通索引（与 SQLite 一致），列表查询组合 `tenant_id + is_deleted`。

### 5.2 迁移步骤（简述）

1. 冻结写路径或进入维护窗；确认 `schema_migrations.version = '4'`。  
2. 按 §5.1 生成 MySQL DDL（可由同结构脚本改类型；保持表名/列名不变）。  
3. 导出 SQLite → CSV/JSONL（或 `sqlite3 .dump` 后改写类型）。**PII 密文列与 `password_hash` 原样搬迁**；主密钥单独在新主机注入（见 [认证与加密 §5.4](./auth-security.md)）。  
4. MySQL 建库建表 → 按 FK 依赖序导入（先 `sys_tenants` → `sys_depts` → 用户/角色…）→ 校验行数与抽样业务键。  
5. 切换 `platform` 连接串；跑 Monitor / Studio API 冒烟（登录、租户隔离、部门 data_scope、刷新、读本人 PII、下仿真单、查实验、菜单鉴权）。  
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
| 跨库物理分租户 | 超大规模时每租户独立 DB；现行为单库 `tenant_id` 逻辑隔离 |
| Postgres | 与 MySQL 类似的类型替换；优先 `TIMESTAMPTZ` + `JSONB` |
| ORM 迁移工具 | 实现量上来后再引入；仍以本 DDL 与 `schema_migrations` 为源 |

---

## 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.1.0 | 2026-12-07 | 首版：platform.db 表设计 + SQLite DDL + MySQL 迁移说明 |
| v0.2.0 | 2026-12-07 | `sys_` RBAC 重命名；新增 `sys_menus`/`sys_role_menus`；全业务表软删；`schema_migrations`→`2` |
| v0.3.0 | 2026-12-07 | rev3：口令哈希与 PII 密文列；`sys_refresh_tokens` / `sys_crypto_keys`；对齐认证文档 |
| v0.4.0 | 2026-12-07 | rev4：`sys_tenants` / `sys_depts` / `sys_role_depts`；租户隔离 + 组织 data_scope；菜单 RBAC 按租户；`schema_migrations`→`4` |
| v0.4.1 | 2026-12-07 | §2.2 交叉链接 [数据权限拦截](./data-permission-intercept.md) |
| v0.4.2 | 2026-12-07 | D8/`audit_index` 交叉链接 [审计 / 风险日志](./audit-logging.md) |
| v0.4.3 | 2026-12-07 | 种子菜单 `menu-studio`（`/studio`）；设置键 `studio_api_url`（原 `research_api_url`，已有库需手工改 JSON 或重灌） |
| v0.4.4 | 2026-12-07 | 种子菜单中文名对齐系统管理面；studio API 已读写 `sys_roles`/`sys_menus`/`sys_role_menus`（缺库自动灌 DDL） |
