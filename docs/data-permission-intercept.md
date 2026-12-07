# mystabx 高性能数据权限拦截

| 项 | 内容 |
|---|---|
| 文档版本 | v0.1.1 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | 设计稿；「必须 / 禁止」为可验收约束 |
| 配套文档 | [产品设计](./product-design.md) · [架构设计](./architecture.md) · [数据库设计](./database-design.md) · [认证与加密](./auth-security.md) · [审计 / 风险日志](./audit-logging.md) |
| Schema | `platform.db` revision **4**（`sys_tenants` / `sys_depts` / `data_scope`） |

> 本文规定：**请求级主体（Principal）如何解析、在何处强制行级数据范围、如何用缓存避免部门闭包 N+1、默认拒绝与平台管理员旁路规则**。  
> 菜单/`permission` RBAC 仍以 [认证与加密](./auth-security.md) + [数据库设计](./database-design.md) 为准；本文专注 **租户硬隔离 + `data_scope` 行过滤** 的拦截与性能路径。  
> **不**包含实现代码；Gateway **不**解析用户 JWT，不参与本拦截链。

---

## 1. 目标与边界

### 1.1 目标

1. **每次受保护请求**都能得到一份不可伪造的请求级 Principal（`tenant_id`、`user_id`、主属/有效部门、有效 `data_scope`）。  
2. **行级过滤强制在服务端**：列表/点查/写前校验一律带 `tenant_id` + 范围谓词；前端藏行不是安全边界。  
3. **高性能**：部门子树闭包一次解析、进程内缓存；谓词走可索引列；避免按行相关子查询。  
4. **默认拒绝**：缺主体、缺租户、缺范围元数据、无法判定资源归属 → 拒绝或空结果（策略见 §5）。  
5. **旁路极窄**：仅明确标记的平台/本地 owner 管理面可跳过部门范围；**永不**静默跳过 `tenant_id`（跨租户旁路另见 §6）。

### 1.2 非目标

| 非目标 | 说明 |
|---|---|
| 独立权限微服务 | 首期嵌入 research FastAPI / Monitor；同一套 Principal 契约 |
| 云 SaaS 运营面跨租户运营账号 | 产品非目标；若未来需要须单独「运营主体」设计 |
| ORM 全局魔法过滤器无审计 | 禁止「看不见的隐式 SQL」而无显式 Principal 绑定点 |
| Gateway / CTP 路径行过滤 | Gateway 不认用户；交易意图在 Runtime/Monitor 已鉴权后注入 `actor` |

### 1.3 与既有模型对齐

| 层 | 含义（已决） | 本文落点 |
|---|---|---|
| 租户 | 硬边界；会话绑定 `tenant_id` | Principal 必填；所有租户拥有表强制等值谓词 |
| `data_scope` | `all` / `dept_and_children` / `dept` / `self` / `custom` | 有效范围算法 + 行谓词模板 |
| `sys_depts` | 租户内树 | **闭包缓存**（ancestor/descendant 集合） |
| 软删 | 鉴权/列表 `is_deleted = 0` | 展开角色、部门、白名单一律过滤软删 |
| 菜单 RBAC | 角色→菜单/`permission` | 先过功能权限，再过行范围（§4） |

有效范围（与库表设计一致）：先取用户各角色 `data_scope` 的**并集（最宽）**；若 `sys_users.data_scope` 非空则再与之取**更紧**一方。

---

## 2. 请求级主体（Principal）

### 2.1 字段（逻辑）

每个 HTTP/WS 受保护请求（以及经鉴权后进入平台写路径的内部调用）绑定一个不可变快照：

| 字段 | 类型 | 说明 |
|---|---|---|
| `tenant_id` | string | 会话租户；**强制** |
| `user_id` | string | `sys_users.id`（= JWT `sub`） |
| `username` | string | 审计展示；不作强制键 |
| `primary_dept_id` | string \| null | 用户主属部门 |
| `role_codes` | string[] | 活跃角色码（本租户） |
| `permissions` | set\<string\> | 本租户菜单 `permission` 并集（可懒加载） |
| `effective_data_scope` | enum | 计算后的有效范围（§1.3） |
| `dept_ids` | set\<string\> | **行过滤用部门集合**（见下） |
| `perm_ver` | int \| string | 与 JWT/`/auth/me` 对齐；角色/菜单/组织变更 bump |
| `bypass` | flags | 见 §6；默认全 false |
| `trace_id` | string | 审计关联 |

**`dept_ids` 如何填：**

| `effective_data_scope` | `dept_ids` |
|---|---|
| `all` | 空集表示「本租户不限部门」（仍强制 `tenant_id`） |
| `dept` | `{ primary_dept_id }`（缺失主部门 → 拒绝或等价 `self`，产品默认：**拒绝列表业务表**） |
| `dept_and_children` | `closure(primary_dept_id)` 含自身与全部未软删子孙 |
| `custom` | `sys_role_depts` 活跃部门并集（默认**不**自动扩子树；需显式勾选） |
| `self` | 空集；行谓词改用 `owner_user_id = user_id`（或表约定的 actor 列） |

### 2.2 解析时机

```text
Authorization: Bearer <access>
        │
        ▼
JWT 验签 + exp + 可选 perm_ver 检查
        │
        ▼
Load / cache Principal 快照
  - 读 sys_users（tenant_id, dept_id, data_scope, status, is_deleted）
  - 展开 sys_user_roles → sys_roles（同租户、未软删）
  - 计算 effective_data_scope
  - 解析 dept_ids（命中部门闭包缓存）
  - （按需）展开 permissions
        │
        ▼
写入 request-scoped 上下文（ContextVar / 中间件 state）
        │
        ▼
下游 handler / 查询构建器只读 Principal；禁止再信客户端传来的 tenant_id
```

**必须：**

- Principal 仅由服务端根据令牌 + `platform.db` 生成。  
- 请求体/查询参数中的 `tenant_id` **不得**覆盖会话租户（跨租户运营旁路除外且须独立审计，§6）。  
- `status=disabled` 或 `is_deleted=1` 的用户 → 401/403，不签发有效 Principal。

**禁止：**

- 把完整 `dept_ids` 塞进 JWT（树变更后幽灵授权；token 过大）。  
- 在无 Principal 的路径上执行租户拥有表的读写。

### 2.3 进程边界

| 入口 | Principal 来源 |
|---|---|
| research FastAPI（UI/SDK） | 验 JWT → 绑定 Principal（推荐首期主路径） |
| Monitor（C++/并列服务） | 验同一 access JWT（或公钥）；展开规则与 FastAPI **同契约** |
| strategy-worker | 任务创建时固化 `actor` + `tenant_id` + 范围快照；Worker **不得**自抬范围 |
| Gateway | **无**用户 Principal |

---

## 3. 拦截落点：API 层 vs 查询层

### 3.1 两层分工（必须同时存在）

```mermaid
flowchart TB
  REQ[HTTP/WS 请求] --> MW[鉴权中间件 / 依赖]
  MW --> P[绑定 Principal]
  P --> PERM[功能权限：permission 码]
  PERM --> H[Handler / 用例]
  H --> QB[查询构建 / Repository]
  QB --> RF[行过滤器：tenant + data_scope 谓词]
  RF --> DB[(platform.db)]
```

| 层 | 做什么 | 不做什么 |
|---|---|---|
| **API / 中间件** | 验票、绑定 Principal、功能权限（菜单 `permission`）、统一 401/403、注入 `trace_id` | **不**在中间件里拼具体业务 SQL；不假设所有接口同一张表 |
| **查询 / Repository** | 对**每条**访问租户拥有表的 SQL 应用行过滤器；点查后二次归属校验 | 不信任 Handler「我已经过滤了」的口头约定而无共享过滤器 |

**为什么不全放 API 层？**  
Handler 易漏；列表预过滤与 `GET by id` 旁路是经典漏洞。行过滤必须沉到**唯一数据访问出口**（查询构建器 / repository 约定）。

**为什么不全放 SQL 触发器？**  
SQLite 触发器难表达 `data_scope` 并集与缓存；跨进程（FastAPI vs Monitor）契约应在应用层统一。DB 层仅保证列与索引存在。

### 3.2 FastAPI 建议挂点

| 挂点 | 职责 |
|---|---|
| `Depends(get_principal)` | 解析 Bearer → Principal；失败 401 |
| `Depends(require_perm("…"))` | 功能权限；失败 403 |
| Repository / DAO 基类 | `apply_row_filter(query, resource_kind)` |
| 写路径 | INSERT/UPDATE 前填 `tenant_id`/`owner_*`；UPDATE/DELETE 先 `assert_row_visible` |

Monitor 侧等价：验票中间件 + 统一 query helper（即使 C++，也须同一谓词语义）。

### 3.3 资源种类与列约定

行过滤依赖业务表上的**可索引归属列**（rev4 已具备方向）：

| 资源类 | 典型表 | 必选列 | 范围列 |
|---|---|---|---|
| 租户拥有业务 | `strategies`, `experiments`, `backtest_jobs`, `trading_accounts`, … | `tenant_id`, `is_deleted` | `owner_dept_id` 和/或 `owner_user_id` |
| 流水 | `orders`, `order_fills`, `positions`, … | `tenant_id` | 经账户/策略关联到 dept/user；列表勿无索引跨表相关子查询（见 §7） |
| 系统配置 | `settings`, `risk_config_versions` | `tenant_id` | 通常 `data_scope=all` 角色 + 功能权限；非部门树 |
| 共享参考 | `instruments`, `products`, … | — | **无**租户过滤；另受功能权限 |

**新表准入：** 凡租户拥有表必须带 `tenant_id`；需部门隔离的表必须带 `owner_dept_id` 和/或 `owner_user_id`，并建组合索引（§7.2）。

---

## 4. 行过滤器（谓词模板）

### 4.1 默认模板（列表）

伪 SQL（语义；实现可用查询构建器）：

```sql
-- 公共
WHERE tenant_id = :principal.tenant_id
  AND is_deleted = 0
  AND (
    -- 按 effective_data_scope 选择单一分支；禁止拼出恒真 1=1 除非 all
    CASE
      WHEN :scope = 'all' THEN 1
      WHEN :scope = 'self' THEN owner_user_id = :principal.user_id
      WHEN :scope IN ('dept', 'dept_and_children', 'custom')
        THEN owner_dept_id IN (:principal.dept_ids)   -- 绑定展开为参数列表
      ELSE 0   -- deny-by-default
    END
  )
```

**点查：** `WHERE id = :id AND <同上>`；0 行 → 404 或 403（对外统一「不可见」策略建议 **404**，防枚举可另议；管理审计记 403 语义）。

**写（UPDATE/软删）：** 先点查可见 → 再改；禁止 `UPDATE … WHERE id=?` 无租户/范围谓词。

### 4.2 `owner_id` 与 `dept_id` 并存

| 场景 | 规则 |
|---|---|
| 表同时有 `owner_user_id` + `owner_dept_id` | `self` 用 user；部门类 scope 用 dept；**写入时两者都填**（dept 取创建者主属或显式指定且须在创建者可见闭包内） |
| 仅有 `owner_user_id` | 部门 scope 可映射为「可见部门内用户集合」——**禁止**运行时 `IN (SELECT user_id FROM sys_users WHERE dept_id IN …)` 无缓存；应物化 `visible_user_ids` 短 TTL 缓存或要求表补 `owner_dept_id` |
| 推荐 | 业务表**优先落 `owner_dept_id`**，列表走 `IN (dept_ids)` |

### 4.3 与功能权限的顺序

```text
1) 认证（有 Principal）
2) 功能权限 permission（能否进该 API）
3) 行范围（能看见哪些行）
```

有菜单权限但 scope=`self` → 只能看自己的行。  
无菜单权限即使 `data_scope=all` → 403（不进查询）。

---

## 5. 默认拒绝（Deny-by-default）

| 条件 | 行为 |
|---|---|
| 无/无效 access | 401 |
| 用户禁用/软删 | 401/403 |
| Principal 缺 `tenant_id` | **拒绝**（编程错误；勿默认真 local） |
| `effective_data_scope` 无法计算（无角色） | 403；业务列表空且管理 API 拒绝 |
| 部门类 scope 但 `dept_ids` 为空 | **拒绝**业务列表/点查（防「空 IN」被实现成全表） |
| 未知 `data_scope` 枚举 | 拒绝 |
| 共享表以外、未登记资源类 | 拒绝访问直至登记过滤器 |
| 客户端提交的归属字段超出可见闭包 | 拒绝写入 |

**空 `IN ()` 陷阱：** 部分 SQL 引擎对 `IN ()` 语法非法或语义不清。实现必须：部门类 scope 且集合为空 → **短路返回空结果或 403**，禁止生成无租户约束的全表扫描。

---

## 6. 旁路（Bypass）——谨慎

### 6.1 允许的旁路类型

| 标志 | 含义 | 谁可以 | 仍强制 |
|---|---|---|---|
| `bypass.dept_scope` | 跳过部门/`self` 行过滤 | 本租户 `owner` / `admin` 且功能权限允许的**管理面 API**；或 `is_local_owner=1` 的本地维护路径 | **`tenant_id` + `is_deleted`** |
| `bypass.tenant` | 跨租户 | **默认禁止**。仅未来显式「平台运营」主体；首期不实现 | — |
| 内部系统任务 | Runtime 落流水等 | 进程身份，非用户 JWT；按任务绑定的 `tenant_id` 写入 | 不得借用用户 bypass 旗标抬权 |

### 6.2 规则

1. **旁路默认关闭**；须 Principal 显式 flag + 该路由白名单双重满足。  
2. 列表管理 API 若旁路部门范围，仍必须 `tenant_id = principal.tenant_id`。  
3. 每次旁路命中写审计：`actor`, `bypass_flags`, `path`, `trace_id`（类别建议 `auth.bypass`；异步写路径见 [审计 / 风险日志](./audit-logging.md)）。  
4. **禁止**全局中间件「admin 则不过滤」而不区分路由。  
5. `is_local_owner` **不是**跨租户上帝模式；只在本租户 + 配置允许时抬 `bypass.dept_scope`。  
6. JWT 内**不得**自带 `bypass=true`；旗标仅服务端根据角色/用户列计算。

---

## 7. 性能设计

### 7.1 部门闭包缓存（避免 N+1）

**问题：** 每次请求递归查 `sys_depts.parent_id` 或对每个业务行相关子查询子树 → 延迟与锁竞争。

**方案（首期 SQLite 本机）：**

| 缓存 | Key | Value | 说明 |
|---|---|---|---|
| 租户部门森林 | `dept_forest:{tenant_id}` | 邻接表或 parent→children 映射 + `updated_at` | 仅未软删节点 |
| 节点闭包 | `dept_closure:{tenant_id}:{dept_id}` | 子孙 id 集合（含自身） | 由森林一次性 DFS/BFS 导出 |
| 用户 Principal 片段 | `principal:{tenant_id}:{user_id}` | scope、`dept_ids`、`perm_ver`、角色摘要 | 请求热路径 |

**构建闭包：**

1. 读入该租户全部活跃 `sys_depts`（单查询；体量通常很小）。  
2. 内存建树；对需要的根做 DFS 得闭包。  
3. **禁止**在业务列表 SQL 内对每一行 `WITH RECURSIVE` 关联（除非运维一次性报表）。

`custom` 多根：对白名单每个 dept_id 取闭包（若产品改为「含自动子树」）再并集；现行产品默认**不含**自动子树 → 直接使用白名单 id 集合，零闭包扩展。

### 7.2 索引与谓词形状

优先等值/IN 在索引列上：

| 查询模式 | 建议索引（已有或实现期补） |
|---|---|
| 租户列表 | `(tenant_id)` 或 `(tenant_id, is_deleted)` 部分索引 |
| 部门范围列表 | `(tenant_id, owner_dept_id)` WHERE `is_deleted=0` |
| 本人列表 | `(tenant_id, owner_user_id)` WHERE `is_deleted=0` |
| 部门树 | `sys_depts(tenant_id)`、`parent_id`（DDL 已有） |

**禁止（热路径）：**

- `WHERE owner_dept_id IN (SELECT id FROM sys_depts WHERE … RECURSIVE …)` 相关子查询。  
- 对大结果集逐行应用 Python 过滤代替 SQL 谓词（除非结果已按租户限制且极小）。  
- 为「灵活」选择未索引的 JSON 字段做范围键。

**`IN` 列表过大：** 单用户闭包一般远小于 SQLite 变量上限；若异常过深树，可改「临时表/闭包表 JOIN」。首期组织深度按机构树（通常 < 数千节点）设计。

### 7.3 TTL 与失效

| 事件 | 失效动作 |
|---|---|
| 部门创建/移动/软删/改 `parent_id` | 删 `dept_forest:{tenant}` + 该租户全部 `dept_closure:*`；bump 租户 `org_ver` |
| `sys_role_depts` 变更 | 失效相关角色用户的 `principal:*`；bump `perm_ver` |
| 用户改 `dept_id` / `data_scope` | 失效该 `principal:*` |
| 角色 `data_scope` 或用户角色绑定变更 | 失效对应用户 Principal；bump `perm_ver`（促使 JWT/前端刷新） |
| 菜单授权变更 | bump `perm_ver`；权限集缓存失效（行 `dept_ids` 可不变） |

**TTL（进程内）：**

| 条目 | TTL 建议 | 备注 |
|---|---|---|
| `dept_forest` / closure | 5–15 分钟 **或** 事件失效（优先事件） | 组织变更低频；事件失效为主，TTL 为兜底 |
| `principal` 片段 | 30–120 秒 或 `perm_ver` 比对 | 与 access JWT 寿命同量级即可 |
| permissions 集合 | 同 principal | |

**单机多进程：** FastAPI 与 Monitor 各有进程内缓存时，**写路径必须发失效信号**（SQLite 旁路表/`data/platform/cache_bust` 版本号文件 / 或 DB 中 `sys_tenants` 上的 `org_ver`/`perm_ver` 列——实现期二选一）。首期推荐：**租户级整型版本号**存 DB，缓存命中时比对版本，避免依赖 Redis。

### 7.4 SQLite 本机优先；Redis 可选

| 阶段 | 缓存后端 |
|---|---|
| Phase 1–2（默认） | **进程内 dict/LRU** + DB 版本号比对；可选 `platform.db` 内轻量表存闭包物化（若树很大） |
| Phase 3+ | 可选 **Redis** 存 forest/closure/principal；同一失效事件双删；密钥与网络策略按机构部署 |

未引入 Redis 前，**禁止**把缓存正确性建立在「假设单 worker」上而不做版本号；`uvicorn` 多 worker 时以 DB `perm_ver`/`org_ver` 为准。

### 7.5 热路径预算（设计目标）

| 步骤 | 目标 |
|---|---|
| JWT 验签 | 亚毫秒～毫秒（本机） |
| Principal 缓存命中 | 微秒级字典；无 SQL |
| Principal 冷构建 | 1–3 次短 SQL（用户、角色、role_depts）+ 内存闭包 |
| 业务列表 | 单条 SQL，谓词可走索引；无 per-row 子查询 |

---

## 8. 端到端时序（摘要）

```text
UI/SDK
  → Bearer access
  → FastAPI 中间件：验签 → Principal（缓存）
  → require_perm
  → Handler
  → Repository.apply_row_filter(tenant_id + scope 谓词)
  → SQLite
  → 审计（拒绝/旁路/写）
```

登录与 `/auth/me` 可预计算并返回 `effective_data_scope` 与部门摘要供 UI 展示；**强制仍以服务端请求级 Principal 为准**。

---

## 9. 分期

| 阶段 | 交付 |
|---|---|
| Phase 1 | Principal 契约 + FastAPI `Depends`；租户谓词强制；`self`/`all` 行过滤；进程内缓存骨架 |
| Phase 2 | `dept` / `dept_and_children` / `custom`；闭包缓存 + 组织变更失效；Monitor 同契约；审计旁路 |
| Phase 3 | 管理面旁路白名单打磨；可选 Redis；可选闭包表；多 worker 版本号演练；实验 ACL 与行过滤协同 |

---

## 10. 验收判据

| ID | 判据 | 期望 |
|---|---|---|
| DPI-1 | 无 Principal 读租户拥有表 | 拒绝；集成测试覆盖 |
| DPI-2 | 会话 `tenant_id=A` 读 B 行 | 不可见（A16） |
| DPI-3 | `data_scope=dept` | 不可见他部门 `owner_dept_id`（A17） |
| DPI-4 | `dept_and_children` | 可见子孙部门行；改 parent 后旧闭包失效 |
| DPI-5 | `custom` 未勾选的部门 | 不可见；软删 `sys_role_depts` 后不可见 |
| DPI-6 | `self` | 仅 `owner_user_id=本人` |
| DPI-7 | 空 `dept_ids` 的部门 scope | 不落全表；短路空/403 |
| DPI-8 | 管理旁路 | 仅白名单路由；仍限本租户；有审计 |
| DPI-9 | 列表 SQL 热路径 | 无对 `sys_depts` 的相关递归子查询 |
| DPI-10 | 组织/角色变更 | Principal/闭包缓存失效或版本号递增后可见性正确 |
| DPI-11 | Gateway | 无用户数据权限拦截逻辑冒充业务鉴权 |

---

## 11. 实现勾子（非规范代码，仅目录暗示）

```text
research/api/
  deps/principal.py          # get_principal / require_perm
  middleware/auth.py         # 可选：统一 401
research/auth/
  scope.py                   # effective_data_scope 算法
  dept_closure.py            # forest + closure 缓存
  row_filter.py              # 谓词应用
platform/runtime/Monitor     # 同契约验票与过滤（实现语言不限）
```

权威语义以本文与 [数据库设计 §2.2](./database-design.md) 为准；上述路径可在实现期微调，不得削弱两层强制。

---

## 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.1.0 | 2026-12-07 | 首版：请求级 Principal、API+查询双层拦截、部门闭包缓存、行谓词、默认拒绝、旁路规则、SQLite 优先性能与失效 |
| v0.1.1 | 2026-12-07 | 旁路审计交叉链接 [审计 / 风险日志](./audit-logging.md) |
