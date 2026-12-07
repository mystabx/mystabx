# mystabx 实现差距（对照设计稿）

| 项 | 内容 |
|---|---|
| 日期 | 2026-12-07（Asia/Shanghai） |
| 对照文档 | 产品 v0.3.12 · 架构 v0.3.12 · 数据库 v0.4.3（schema rev4）· 认证 v0.1.2 · 数据权限 v0.1.1 · 审计 v0.1.0 · CTP 异步 v0.1.0 · CLI11 v0.1.0 |
| 对照代码 | 工作区磁盘（分支 `main`）。已提交 HEAD 仍是 `research/` 包根；工作区把研究包改到了未提交的 `studio/`，并带有未提交的 UI。下文按磁盘上的源码描述，不把未提交文件写成已发布。 |

仓库仍停在 **Phase 0 骨架**。最完整的交付是 `schemas/sql/platform_v1.sqlite.sql`（32 张表，`schema_migrations.version = 4`）。可执行行为大多是占位函数、进程打印一行后退出，或浏览器内存里的演示数据。

---

## 1. 已落地、且与设计一致

| 项 | 代码里实际有的 |
|---|---|
| 目录边界 | `platform/{engine,backtest,runtime,catalog,ipc,gateway,bindings}`、`ui/`、`schemas/`、`deploy/config/sim.toml`、`examples/{hello_factor,sim_ping}`、`data/README.md`。engine 只链 catalog，不链 gateway（A8 方向）。 |
| CTP 隔离 | `MYSTABX_WITH_CTP` 默认关。打开时才包含 `platform/gateway/third_party/ctp/include` 的 `ThostFtdc*.h`，并在 macOS 上尝试链接同目录 framework。`gateway.cpp` **没有**调用这些 API。 |
| 默认仿真 | `Runtime::start()` 在 `mode==live && !allow_live` 时返回 false。`main` 把 mode 写死为 `sim`、`allow_live=false`。 |
| 缺快照拒绝 | `platform/backtest` 与 `studio.backtest` 在 `data_snapshot_id` 为空时不接受任务。没有回放。 |
| 缺历史不编造 | `Catalog::list_history` 固定返回空；`studio.data` 只判断路径是否存在。 |
| 风控最小检查 | `Guardian::check` 拒绝非正手数和超过 `max_order_volume`（默认 5）。不读 `sim.toml`，不写审计。 |
| IPC 帧头 | `FrameCodec` 做长度前缀编解码，magic `MSTX`。不是 FlatBuffers，没有 SHM/UDS 套接字。 |
| 研究 HTTP 面 | FastAPI 绑 `127.0.0.1:8000`：`/health`、`/v1/auth/me`、`/v1/auth/can`、`/v1/settings/workspace`（GET/PUT）、`/v1/factor/compile`、`/v1/admin/users`（GET/POST/DELETE）、`/v1/admin/roles|menus|permissions`（读写 `platform.db` sys_*；缺库自动灌 DDL）、`/v1/admin/risk`（GET/PUT）、`/v1/admin/compliance`、`/v1/admin/stability`（GET/POST）。用户与风控/合规/压测仍是进程内副本；角色/菜单/权限打开 `platform.db`；不连 CTP，不写 Guardian。 |
| 前端壳 | Vue 3 + Vite + TS + Vue Router + Pinia + **vxe-table**（用户/角色/菜单/权限/审计列表）。热行情示例是模块级 `TickRingBuffer` + `shallowRef`，只推入一条假 Tick。 |
| 启动脚本 | `start.sh` 编 `mystabx-gateway` / `mystabx-runtime`，再起 studio API 与 Vite（`127.0.0.1:5173`，代理 `/studio-api`、`/monitor-api`）。脚本写明 C++ 进程退出即算成功，Monitor 尚未监听。 |
| 库表文本 | 租户、部门树、`data_scope`、软删列、部分唯一索引、Argon2id/PII/refresh/密钥元数据列、`audit_index`、种子 `tenant-local` / `ROOT` / `local-owner` / 中文菜单名与 `studio_api_url`。studio admin RBAC 路由打开 `data/platform/platform.db`（可用 `MYSTABX_PLATFORM_DB` 覆盖）。 |

工作区 Python 包根是 `studio/`（`auth`、`settings`、`data`、`factor`、`experiment`、`backtest`、`sim`、`admin`、`api`、`db`）。**没有** `studio/strategy`。

---

## 2. 只有骨架

| 计划模块 | 现状 |
|---|---|
| `studio._engine` / nanobind | `MYSTABX_BUILD_BINDINGS` 默认 OFF。`platform/bindings` 只有一个打印说明的 custom target。`pyproject.toml` 依赖了 Polars，源码未使用。 |
| 因子 / 回测 / catalog | 计划 dict、空矩阵、`skeleton accepted`、空列表。无 Parquet、无 PIT、无算子。 |
| Gateway / Runtime | 入队一条 mock heartbeat 后进程退出。`MonitorApi::health_json()` 返回字符串，不 bind `:8787`。无订单状态机。 |
| 策略编辑 / 沙箱 | 策略页是文案占位。`package.json` 无 Monaco。无 Worker、无导入白名单。 |
| 大表 / K 线 | `FactorGridStub.vue` 是普通 `<table>`。`chartStub.ts` 的 `dispose` 为空。 |
| 管理台 | 用户列表查询与增删改走 Studio `/v1/admin/users`（提交后查询，不是输入即滤）。角色/菜单/权限走 `/v1/admin/roles|menus|permissions`（`platform.db`）。风控/设置/合规/压测走对应 studio 路由。审计/字段仍是 Pinia + `ui/src/mocks/seed.ts`。 |
| 登录 | `useAuthStore` 用源码里的演示口令比对，会话 JSON 写入 `localStorage`。不调 `/auth/login`（该路由也不存在）。 |
| 测试 | `tests/README.md` 只有目标目录说明。CMake `enable_testing()` 没有 `add_test`。 |
| FlatBuffers | `schemas/ipc.skeleton.fbs` 只有 `Heartbeat`。 |
| CLI | `mystabx-gateway` / `mystabx-runtime` 的 `main()` 不读 `argc/argv`，不读 `sim.toml`。 |

`examples/hello_factor` 只打印因子计划 dict。`examples/sim_ping` 请求 Monitor `/v1/snapshot`，失败则返回 `unavailable`。

---

## 3. 相对已决约束的质量问题

### 租户

DDL 与种子有 `tenant_id`。FastAPI 的 `Principal` 只有 `actor` 和 `roles`，没有 `tenant_id`。`/auth/me` 固定返回 `local-dev`。UI 路由不按租户裁剪。请求体里的租户无法被覆盖，是因为根本没有会话租户。

### 软删

SQL 有 `is_deleted` + `deleted_at` 和部分唯一索引。应用层没有 `UPDATE is_deleted`。UI「删除」直接从数组去掉。没有「撤销授权 = 软删、再授权 = 复活同一主键」。

### 认证与加密

`pyproject.toml` 没有 Argon2、JWT、AES 库。没有 `/auth/login|refresh|logout|password`。口令不是哈希；PII 不是 `enc:v1` 信封；refresh 不入库。UI 把会话放在 `localStorage`，与「access 只放内存、refresh 用 HttpOnly」相反。`AuthClient.can()` 对带 `analyst` 的写死主体几乎一律允许；`/v1/settings` 与 `/v1/factor` 没有验票。Gateway 源码里也没有用户 JWT，这一点与「Gateway 不验用户票」一致，但是因为还没有票。

### 数据范围拦截

没有请求级 Principal 加载、`require_perm`、行过滤器、部门闭包缓存或默认拒绝。`data_scope` 只出现在 SQL。UI 种子角色码（如 `solo_owner` / `sim_trader`）和独立「权限管理」页，与库里的 `owner|analyst|trader|risk_admin|admin` 以及「权限码挂在 `sys_menus.permission`、首版不建 `sys_permissions`」不是同一套模型。种子菜单有部门/租户页，Vue 路由没有这两页，多了权限页和字段页。

### 审计

`audit_index` 表和索引在 DDL 里。没有 `audit.emit`、有界队列、JSONL、`audit.toml`。Guardian 拒绝不产生 `risk.reject`。系统页的审计列表是种子数组。

### CTP 有序总线

`CallbackQueue::enqueue` 在互斥锁下 `push` 到无界 `std::queue`，不是 `try_push`，也不区分「行情可丢旧、回报禁止丢」。Runtime 不消费该队列，没有单写者订单线程。无 SHM、无 UDS。头文件已在仓库中，默认构建不链接；一旦有人在回调里直接改仓，现有队列还接不住 R2/R14。

### CLI11

仓库没有 CLI11 头文件、FetchContent 或 `CLI::App`。没有 `--help`/`--version`、`MYSTABX_*` env 绑定、`ParseError` 退出码。`sim.toml` 没被 C++ 读取。没有 `MYSTABX_ENABLE_LIVE` 构建开关；live 双闸只实现了运行时布尔值，而且入口没有从配置读它。

### 其它

- `Guardian` 用 `double` 存亏损阈值，`max_daily_loss` 未参与判断；库表金额约定是十进制字符串。
- `start.sh` 把「进程马上退出」当成 gateway/runtime 健康。
- 工作区里 `ui` 的 `typecheck` / `build` 已改为 `vue-tsc -p tsconfig.app.json`（尚未提交）。solution `tsconfig.json` 仍是 `files: []`；不带 `-p` 的 `vue-tsc --noEmit` 不会检查 `.vue`。

---

## 4. 优先缺口

1. **登录与库表接上。** Argon2id、access JWT、refresh 只存哈希、`is_deleted=0` 且 `status=active`、会话带 `tenant_id`。替换 UI 的演示口令和 `localStorage` 会话。在此之前，管理页上的增删改不是权限系统。
2. **C++ 入口改用 CLI11，并读 `sim.toml`。** 补上 help/version、env 优先级、live 双闸（构建开关 + `allow_live`）。口令不要做成推荐的 argv。
3. **先放行过滤器挂钩，再做部门闭包缓存。** 受保护查询统一带 `tenant_id` 与 `is_deleted=0`；`data_scope` 可先只实现 `all`/`self`，但缺 Principal 必须拒绝。
4. **nanobind + 一条真实算子 + Parquet 快照读取**，否则 Hello Factor 与回测拒绝只是字符串检查。
5. **Mock 上也要有界队列和 Runtime 单写者线程**，再谈调用已入库的 CTP 头文件。行情满队列可丢，回报不可丢。
6. **审计只追加路径**（入队、JSONL、`risk.*` 不可被配置丢掉），放在任何下单路径之前。
7. **补 `studio.strategy` 与受控进程**之后，再接 Monaco、vxe-table 虚拟表和 Lightweight Charts。浏览器继续只编辑和展示。

Phase 3 的部门闭包缓存、OIDC、MySQL 迁移、聚合 `platform` CLI，都依赖上面 1–3 先存在。
