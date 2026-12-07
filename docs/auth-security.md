# mystabx 用户认证与数据加密

| 项 | 内容 |
|---|---|
| 文档版本 | v0.1.5 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | 设计稿；「必须 / 禁止」为可验收约束 |
| 配套文档 | [产品设计](./product-design.md) · [架构设计](./architecture.md) · [数据库设计](./database-design.md) · [数据权限拦截](./data-permission-intercept.md) · [C++ CLI/配置（CLI11）](./cli-config.md) |
| Schema | `platform.db` revision **4**（见 DDL / 库表文档；认证列自 rev3） |

> 本文规定 Vue UI ↔ FastAPI / Monitor 的认证会话，以及密码哈希、敏感用户信息静态加密与密钥管理。  
> **不**包含实现代码；密钥与口令**永不**写入仓库。

---

## 1. 目标与边界

### 1.1 目标

1. **可认证身份**：每个 API / 写操作可归因到 `sys_users.id`（`actor`），并展开 RBAC（角色 + 菜单权限码）。  
2. **传输保护**：浏览器与本机/机构入口之间使用 TLS（或等价本机 loopback 信任边界说明）。  
3. **静态保护**：口令不可逆；敏感用户 PII 字段级加密；密钥不进 `platform.db`。  
4. **与现有分层一致**：`studio.auth` / `ui` 只做客户端；**强制与落库在 `platform`（Monitor 等）**。  
5. **solo → institution 同一套契约**：单用户可本地简化 UX，不取消权威校验（见产品 / 架构 solo 口径）。

### 1.2 非目标

| 非目标 | 说明 |
|---|---|
| 云 SaaS 多租户 IdP | 自托管；机构可另接 SSO（Phase 3+），首期本地账号 |
| 浏览器直连 CTP / Gateway | 禁止；前端不持柜台会话 |
| 口令可逆「加密存储」 | **禁止**；口令只能哈希 |
| 把主密钥写入 SQL / git | **禁止** |

### 1.3 术语澄清（哈希 vs 加密）

| 数据 | 处理 | 原因 |
|---|---|---|
| 登录口令 | **单向哈希**（Argon2id） | 验证相等即可；必须不可逆 |
| 敏感用户信息（显示名、邮箱、手机等） | **字段级加密**（AES-256-GCM） | 授权后需解密展示；防库文件泄露 |
| `username` | **明文**（唯一登录键） | 需按用户名查找；不算秘密，但仍受访问控制 |
| Refresh token | **只存哈希** | 泄露库不能重放有效 refresh |
| CTP 账号 / 柜台密码 | **独立密钥文件**（既有约定） | **永不**入库明文，也不放进 `sys_users` |

「用户信息都需要加密」在本设计中解读为：

- **敏感 PII → 字段级加密（可逆，带密钥）**；  
- **口令 → 哈希（不可逆）**，**不是**加密；  
- **非敏感业务键 / 角色码 / 权限码 → 不加密**（否则 RBAC 与索引无法工作）。

---

## 2. 角色与权威分层

```text
Vue ui/  ──HTTP(S)/WS──►  studio API (FastAPI)  ──►  platform Monitor（权威）
                              │                          │
                              │ studio.auth 预检         │ RBAC 强制 + platform.db
                              ▼                          ▼
                         展示/藏按钮                   sys_* + settings + 审计
```

| 层 | 职责 | 禁止 |
|---|---|---|
| `ui/src/shared/auth` | 持有登录态（access 内存优先）、路由守卫、按权限藏菜单 | 把 Tick 热流放进 Pinia；把 refresh 明文写 localStorage（见 §3.4） |
| `studio.auth` | SDK / Notebook 侧登录与 `can()` 预检 | 信任客户端结果做强制 |
| FastAPI `studio.api` | 对 UI/SDK 暴露 `/auth/*`；校验 JWT；转发或本地读权威库（实现期二选一，见 §3.5） | 跳过 RBAC 写 settings / 策略 |
| platform Monitor | **权威**：验票、展开角色与 `sys_menus.permission`、写审计 | 信任未验票的 `actor` 头 |
| C++ Gateway | 柜台会话；不识别终端用户 | 接受来自 UI 的「用户 JWT」当 CTP 登录 |

RBAC 表与菜单权限以 [数据库设计](./database-design.md) 为准：`sys_users` / `sys_roles` / `sys_user_roles` / `sys_menus` / `sys_role_menus`。

验票之后的**行级数据范围**（`tenant_id` + `data_scope` / 部门闭包 / 默认拒绝 / 管理旁路）不在本文展开，见 [数据权限拦截](./data-permission-intercept.md)。Access JWT 仍不承载完整 `dept_ids`；请求级 Principal 由服务端解析。

---

## 3. 认证流（JWT access + refresh）

### 3.1 为何选 JWT + refresh（而非纯服务端 Session）

- UI 与 studio API、Monitor 可能分端口；Bearer JWT 利于同机多进程与日后反向代理。  
- 短时 **access JWT** + 可吊销 **refresh**（库内只存哈希）兼顾无状态校验与登出/失窃吊销。  
- solo 下仍走同一套 API；可「本机 owner 自动建会话」，但签发逻辑与机构模式相同。

### 3.2 令牌模型

| 令牌 | 寿命（建议） | 内容 | 存储 |
|---|---|---|---|
| Access JWT | 10–15 分钟 | `sub`=`sys_users.id`，`username`，`roles[]`，`perm_ver`，`iss`，`exp` | 浏览器：**内存**（Pinia）；SDK：进程内 |
| Refresh | 7–30 天（可配） | 不透明随机串（≥256 bit） | 浏览器：`HttpOnly`+`Secure`+`SameSite` Cookie（本机 HTTP 开发见 §3.6）；库内：`sys_refresh_tokens.token_hash` |

Access JWT **不**承载完整权限码列表（避免超大 token）；服务端用 `sub` + RBAC 表强制；可用 `perm_ver`（角色/菜单变更计数）促使前端刷新。

**签发密钥**：独立于 PII 数据密钥；文件或环境变量（§5）。算法：`EdDSA`（Ed25519）或 `HS256`（solo 对称亦可）；机构优先非对称以便 Monitor / API 分发验签公钥。

### 3.3 登录 / 刷新 / 登出

```text
登录:
  UI POST /auth/login { username, password }
    → 查 sys_users（is_deleted=0, status=active）
    → Argon2id 校验 password_hash
    → 签发 access JWT + refresh；refresh 哈希入库
    → 审计 login.success / login.failure

刷新:
  UI POST /auth/refresh（带 refresh cookie 或 body）
    → 校验哈希、未过期、未吊销
    → 轮换 refresh（旧立即 revoked）；发新 access

登出:
  UI POST /auth/logout → 吊销该 refresh；清 cookie；审计

当前用户:
  UI GET /auth/me  Authorization: Bearer <access>
    → 返回 actor、roles、可见菜单树（按 sys_role_menus）

鉴权预检:
  UI/SDK POST /auth/can { action, resource }  （展示用）
  写路径仍在 Monitor/API handler 内二次强制
```

### 3.4 Solo 简化（不取消权威）

| 项 | solo | 仍然强制 |
|---|---|---|
| 首启 | 种子 `local-owner`；`password_hash IS NULL` 时允许**本机首次设密**或「仅 loopback 无口令开发模式」（须显式配置 `auth.allow_loopback_anonymous=true`，默认 **false** 于非开发） | 生产 / 机构关闭匿名；一切写操作仍记 `actor` |
| 角色 | 预置 owner + analyst + trader | Guardian / 风控写仍按角色 |
| SSO | 无 | API 形状预留日后 OIDC |

### 3.5 FastAPI 与 Monitor 的验票分工

**推荐（Phase 1–2）：**

1. studio FastAPI 与 Monitor **共用**同一 JWT 验签密钥（或公钥）。  
2. 登录/刷新/设密等身份写路径由 **单一权威服务**处理（默认挂在 studio API 或 Monitor 其一；另一个只验票）。首期建议：**studio API 管登录签发**，Monitor **只验 access JWT** 并强制 RBAC（与「权威在 platform」不矛盾：用户表仍在 `platform.db`，API 进程以受控方式打开该库或经本地 RPC）。  
3. 实现期选定后在部署文档写死；**禁止**两处各自签发互不认可的 token。

### 3.6 TLS 与本机开发

| 环境 | 传输 |
|---|---|
| 本机开发 | `http://127.0.0.1:8000` / `:8787` 可临时明文；视为 loopback 信任边界；**禁止**对局域网 IP 裸奔 |
| 机构 / 远程 | 入口 TLS 终止（Caddy/Nginx）；后端可本机明文；Cookie 设 `Secure` |
| Vue | 只连研究 API / Monitor；`vite` 代理亦不得把密钥写进前端包 |

### 3.7 C++ Gateway 相关（必读）

- Gateway **不**解析用户 JWT；只维护 CTP Md/Td 会话与 IPC。  
- 用户身份在 **Runtime / Monitor 控制面**注入：已鉴权的发单意图带 `actor` / `trace_id`；Gateway 侧审计字段由 Runtime 填写。  
- CTP 账号文件与用户口令、PII 主密钥分离存放（`*.con` / `secrets/` 已在 `.gitignore`）。  
- **平台工具 CLI**（gateway/runtime/运维入口）：柜台口令与工具密钥经环境变量或密钥文件注入，**禁止**把推荐路径写成 `--password` argv（进程列表 / shell history 暴露）；见 [cli-config.md](./cli-config.md)。  
- UDS 控制通道默认仅本机；若将来暴露，须另做节点级互鉴（mTLS 或 shared HMAC），与用户 JWT 分层。

---

## 4. 密码与用户 PII

### 4.1 密码（哈希，不可逆）

| 规则 | 要求 |
|---|---|
| 算法 | **Argon2id**（PHC 字符串整存于 `sys_users.password_hash`） |
| `password_algo` | 固定记录 `argon2id`，便于将来迁移 |
| 盐 | 库内随机；**禁止**全局固定盐 |
| 传输 | 仅 TLS（或 loopback）；前端不预哈希冒充（除非另有 SRP 类方案，首期不做） |
| 禁止 | 可逆加密口令、明文、可逆「可恢复密码」、对称加密口令当哈希用 |

校验伪流程：读行 → 拒绝 `disabled` / 软删 → `argon2.verify(password_hash, input)` → 常量时间比较语义由库保证。

### 4.2 敏感用户信息（字段级加密）

| 列 | 静态形态 | 说明 |
|---|---|---|
| `username` | 明文 | 登录查找键 |
| `password_hash` | Argon2id 串 | 非加密 |
| `display_name` | **密文信封**或 NULL | 展示名属 PII |
| `email_enc` | 密文信封或 NULL | 可选 |
| `phone_enc` | 密文信封或 NULL | 可选 |

**密文信封（建议）：**

```text
enc:v1:<key_id>:<base64url(nonce || ciphertext || tag)>
```

- AEAD：**AES-256-GCM**；每字段独立随机 nonce。  
- `key_id` 对应 `sys_crypto_keys.id`（**仅元数据**；原始密钥字节不在库内）。  
- 解密仅在已鉴权服务端内存中进行；API 响应给本人/管理员的明文不落盘、不写审计全文（审计可记字段名与操作，不记 PII 明文）。

**不加密（示例）：** `status`、`is_local_owner`、角色 `code`、菜单 `permission`、业务订单字段。

### 4.3 库表增量（revision 3；rev4 兼容）

详见 [数据库设计](./database-design.md) 与 `schemas/sql/platform_v1.sqlite.sql`：

- `sys_users` 增加口令列与 `email_enc` / `phone_enc`；`display_name` 语义改为密文信封。  
- 新表 `sys_refresh_tokens`：refresh **哈希**、过期、吊销。  
- 新表 `sys_crypto_keys`：密钥元数据（purpose/algo/status），**无**密钥材料。  
- **rev4：** `sys_users` / `sys_refresh_tokens` 带 `tenant_id`；JWT/会话须携带租户上下文，鉴权查询一律加租户谓词（见库表设计 §2.2）。

---

## 5. 密钥管理（SQLite → MySQL 通用）

### 5.1 密钥种类

| 密钥 | 用途 | 存放 |
|---|---|---|
| **PII DEK**（数据加密密钥） | AES-GCM 加解密用户 PII | 见下；按 `key_id` 可轮换 |
| **JWT 签名密钥** | access JWT | 与 DEK **分离** |
| CTP / 柜台 | Gateway | 既有本地文件；与上两者分离 |

### 5.2 本地（solo）默认

```text
data/
  platform/platform.db          # 无主密钥明文
  secrets/                      # gitignore：secrets/ 与 *.key
    pii-master.key              # 32 字节 DEK 或 KEK 包装结构
    jwt-hmac.key / jwt-ed25519.*
```

- 首启若不存在则生成并 `chmod 600`。  
- 亦可用环境变量覆盖：`MYSTABX_PII_MASTER_KEY`、`MYSTABX_JWT_SIGNING_KEY`（仅注入运行环境，**不**写入仓库）。  
- 开发可用 `.env`（已 gitignore）；文档与示例只给变量名。

### 5.3 轮换

1. 生成新 `key_id`，写入 `sys_crypto_keys`（status=`active`）。  
2. 旧键标 `rotated`；读路径按信封 `key_id` 选键；写路径用新键。  
3. 后台可选重加密；未重加密的旧行仍可读直至淘汰旧键（status=`retired` 前须完成重加密）。

### 5.4 迁到 MySQL（或 Postgres）

| 项 | 做法 |
|---|---|
| 密文列 | **原样迁移**（TEXT/VARBINARY 不透明字节）；应用层加解密不变 |
| `password_hash` | 原样迁移 |
| `sys_refresh_tokens.token_hash` | 原样迁移 |
| 主密钥 | **不**随 mysqldump 进库；在新主机注入同一 DEK/JWT 密钥或经离线包装导入 |
| 类型映射 | 遵循 [数据库设计 §5](./database-design.md)；密文列保持 `TEXT`/`VARCHAR` 或 `VARBINARY` |

双写非首期目标；切换后验：**登录、刷新、读本人 display_name、菜单鉴权**。

### 5.5 禁止清单

- 主密钥、JWT 私钥、CTP 密码提交进 git  
- 用口令派生固定 IV 的 ECB/「可搜索明文」土制方案（首期不做确定性加密检索；邮箱查找若需要，另加 **HMAC 盲索引** 列，不在 v0.1 强制）  
- 前端持有 DEK  

---

## 6. API 与前端约定（摘要）

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/auth/login` | 用户名口令 → access + refresh |
| POST | `/auth/refresh` | 轮换 refresh |
| POST | `/auth/logout` | 吊销 |
| GET | `/auth/me` | 当前用户 + 角色 + 菜单 |
| POST | `/auth/can` | 预检（非强制） |
| POST | `/auth/password` | 修改口令（须旧口令或 solo 首设） |

前端：`Authorization: Bearer <access>`；401 时尝试 refresh，失败跳登录页。权限路由与藏按钮仍须服务端拒绝（架构 A10）。

管理面（首期）：`GET/POST/DELETE /v1/admin/roles|menus` 与 `GET/POST /v1/admin/permissions` 直接读写 `platform.db` 的 `sys_*`（权限码派生自 `sys_menus.permission`）。登录签发仍待按本文替换；现有骨架（`studio/auth` stub、`ui/src/shared/auth/session.ts`）仍是本地演示会话。

---

## 7. 审计与威胁（摘要）

| 事件 | 审计 |
|---|---|
| 登录成功/失败 | `actor` 或尝试用户名、IP/loopback、结果；失败不记口令 |
| 刷新/吊销 | token id，不含明文 refresh |
| 改密、PII 更新 | 字段名 + `actor`；不含明文 PII / 口令 |
| 权限拒绝 | action、resource、actor |

主要威胁与缓解：库文件被拷贝 → PII 密文无 DEK 不可读、口令不可逆；refresh 库泄露 → 仅哈希；XSS → access 放内存、refresh HttpOnly；Gateway 被绕过 → 架构铁律禁止 UI→CTP。

---

## 8. 分期

| 阶段 | 交付 |
|---|---|
| Phase 1 | 登录/刷新/me；Argon2id；solo 首设密；JWT 验票挂到研究 API；`sys_*` rev3 |
| Phase 2 | Monitor 全写路径强制；菜单树下发；审计事件 |
| Phase 3 | 多用户管理 UI；可选 OIDC；PII 键机构 KMS；MySQL 迁移演练 |

---

## 9. 验收判据（摘）

1. 仓库内无真实密钥、口令、`.env` 内容。  
2. `password_hash` 不可从库逆出明文口令；文档与代码审查无「加密存储密码」。  
3. `display_name` / `email_enc` / `phone_enc` 落盘为信封密文或 NULL。  
4. 无 token 或过期 access 访问受保护 API → 401；无权限 → 403（不仅前端藏按钮）。  
5. Gateway 路径无用户 JWT 校验逻辑冒充业务鉴权。  
6. SQLite 与 MySQL 迁移后同一 DEK 可解密 PII；换 DEK 且未重加密则无法解密（预期）。

---

## 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.1.0 | 2026-12-07 | 首版：JWT+refresh、Argon2id、PII 字段加密、密钥管理与 Gateway 边界；对齐 sys_ RBAC |
| v0.1.1 | 2026-12-07 | Gateway/工具 CLI：口令禁止推荐 argv；交叉链接 [cli-config.md](./cli-config.md) |
| v0.1.2 | 2026-12-07 | 交叉链接 [数据权限拦截](./data-permission-intercept.md)；Schema 标注对齐 rev4 |
| v0.1.3 | 2026-12-07 | 平台工具 CLI 目录名改为 `ctp-gateway` / `runtime` |
| v0.1.4 | 2026-12-07 | 平台工具 CLI 目录名改回 `gateway` / `runtime` |
| v0.1.5 | 2026-12-07 | 标注管理面 roles/menus/permissions 已读写 platform.db sys_*；登录签发仍待落地 |
