# mystabx

面向金融机构的开源量化交易平台。

- **研究分析底座**（Python，`studio/` 包根）
- **高性能因子 / 回测 / 策略运行时**（C++，`platform/`）
- **CTP 仿真与历史数据对接**（C++ `platform/gateway`，与计算引擎模块分离）
- **高数据量 Web 前端**（Vue 3 + Vite，`ui/`；含策略 Python 编辑与回测）
- **数据存储与交互**（历史 Parquet + 权威 SQLite + 热行情 SHM；见架构 §8）

仓库：https://github.com/mystabx/mystabx.git  
许可证：MIT No Attribution（见 [LICENSE](./LICENSE)）  
文档版本：**v0.3.19**（2026-12-07，Asia/Shanghai）  
本机工作目录约定：`/Users/x/Documents/mystabx`。

## 架构总览

四层边界一图读懂：UI（Vue）→ Studio API（FastAPI / `studio/`）→ C++ `platform/`（引擎 + Gateway）→ 数据（SQLite / Parquet / SHM）。

![mystabx 分层架构总览](./docs/assets/architecture-overview.svg)

矢量图源文件：[docs/assets/architecture-overview.svg](./docs/assets/architecture-overview.svg)。细节与铁律见 [架构设计](./docs/architecture.md)。

## 文档

完整设计以简体中文维护：

| 文档 | 说明 | 读者 |
|---|---|---|
| [产品设计](./docs/product-design.md) | 定位、用户、能力边界、前端选型、分期路线图、数据能力口径 | 产品 / 机构干系人 / 技术负责人 |
| [架构设计](./docs/architecture.md) | 铁律、两语言与目录、CTP、数据存储（§8）、**策略编辑与受控回测（§6.1b）**、有序事件总线（§9）、**工具 CLI/配置（§17.2）**、前端性能、部署与仓布局 | 架构师 / 核心开发 |
| [CTP 异步风险备忘](./docs/ctp-async-risks.md) | 原生 CTP 多线程回调风险、平台吸收方式、分期映射；含外部参考 URL | 架构 / 交易链路开发 |
| [C++ CLI/配置（CLI11）](./docs/cli-config.md) | platform 工具：env 绑定、子命令、help/version、退出码、密钥不进 argv；含外部参考 URL | 平台 / Gateway / 运维工具开发 |
| [数据库设计](./docs/database-design.md) | `platform.db` 表结构、软删、`sys_*` RBAC、SQLite→MySQL | 后端 / 数据 |
| [认证与加密](./docs/auth-security.md) | 登录 JWT/refresh、口令哈希、PII 字段加密、密钥管理、Gateway 边界 | 全栈 / 安全 |
| [数据权限拦截](./docs/data-permission-intercept.md) | 请求级 Principal、行级 `data_scope` 拦截、部门闭包缓存、默认拒绝与旁路 | 后端 / 安全 |
| [审计 / 风险日志](./docs/audit-logging.md) | 通用审计工具、异步写路径、交易风险类别、租户与订单关联 | 架构 / 风控 / 合规 |

### 阅读顺序

1. 先读 **产品设计**：确认「做什么 / 不做什么」、语言与前端选型、分期目标。  
2. 再读 **架构设计**：按模块落地边界；实现存储与取数时以 **§8** 与铁律为准；CTP 回调路径读 **§9** 与 [异步风险备忘](./docs/ctp-async-risks.md)；C++ 二进制参数面读 **§17.2** 与 [cli-config.md](./docs/cli-config.md)。  
3. 实现身份与库表时读 **数据库设计** + **认证与加密**；落地行级过滤时读 **数据权限拦截**；审计/交易风险日志读 **审计 / 风险日志**。  
4. 「必须 / 禁止」以架构、认证、数据权限拦截与审计文档验收判据为准，不以口头约定为准。

## 语言、目录与数据边界（摘要）

| 层级 | 目录（按功能） | 技术 | 职责 |
|---|---|---|---|
| 研究与编排 | `studio/`（`auth`/`settings`/`data`/`factor` 等 + `api` FastAPI） | Python | 用户侧 API、Notebook、实验、数据摄入编排；Studio API 默认 `127.0.0.1:8000` |
| 计算与执行 | `platform/`（`engine`/`backtest`/`runtime` 等） | C++ | 因子、回测、策略、风控、Monitor；**权限/设置/流水权威存储** |
| 柜台接入 | `platform/gateway` | C++ | CTP（SimNow 起步）；回调零工作量 |
| 前端 | `ui/` | Vue 3 + Vite | 研究浏览与盯盘；只连 Monitor / Studio API，不直连 CTP |
| 数据落盘 | `data/` | Parquet + SQLite + 审计日志 | 布局与交互见 [架构 §8](./docs/architecture.md) |

Python 包根为 `studio/`（例如 `from studio.auth import ...`），经 **nanobind** 绑定 `studio._engine`（不双轨 pybind11）。  
热行情：Gateway → **共享内存 FlatBuffers** → Runtime；下单/控制：**UDS + FlatBuffers**。  
`studio.auth` / `studio.settings` 是用户侧 API；校验、存储与强制在 `platform/`。

前端性能约束（虚拟表、Canvas 图、热数据隔离响应式）见架构文档 §12。

## 状态

P0 仓骨架已落地：`ui/`（Vue 3 + Vite）、`platform/`（CMake C++20）、`studio/`（Python 包 + FastAPI）。实现按 `docs/` 分期路线图推进；`data/` 仅保留布局说明，历史/产物内容 gitignore。

## 参与贡献

1. Fork 本仓库  
2. 新建特性分支  
3. 提交代码与文档  
4. 发起 Pull Request  

贡献前请先阅读 [架构设计中的铁律与语言边界](./docs/architecture.md)。

## 文档变更记录（摘要）

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.3.21 | 2026-12-07 | 用户表模式字典化（个人/机构）并紧凑美化 vxe 表头/单元格 |
| v0.3.20 | 2026-12-07 | 系统角色/菜单/权限联调：`platform.db` sys_* + `/v1/admin/{roles,menus,permissions}` + vxe-table |
| v0.3.19 | 2026-12-07 | CTP 接入目录改回 `platform/gateway`；可执行文件仍为 `mystabx-gateway` |
| v0.3.17 | 2026-12-07 | CTP 接入目录改为 `platform/ctp-gateway`；可执行文件仍为 `mystabx-gateway` |
| v0.3.18 | 2026-12-07 | 可执行文件/目标改回 `mystabx-gateway`（目录保留 `platform/ctp-gateway`） |
| v0.3.12 | 2026-12-07 | 补齐 studio 合同：前端路由/视图、Vite 代理与 API 客户端、settings 键 `studio_api_url`，以及架构图标签 |
| v0.3.11 | 2026-12-07 | 移除「与既有仓库的关系」等外部仓元叙述 |
| v0.3.10 | 2026-12-07 | README 嵌入分层架构总览图（`docs/assets/architecture-overview.svg`） |
| v0.3.9 | 2026-12-07 | 通用审计 / 交易风险日志架构（异步写路径、可配置类别） |
| v0.3.8 | 2026-12-07 | 高性能数据权限拦截设计（Principal / 双层强制 / 部门闭包缓存） |
| v0.3.7 | 2026-12-07 | 租户 + 组织/部门数据隔离；platform.db rev4（`sys_tenants`/`sys_depts`/`data_scope`）；菜单 RBAC 按租户 |
| v0.3.6 | 2026-12-07 | 平台 C++ 工具 CLI11 配置/CLI 规划（cli-config）；架构 §17.2 与产品 Phase 0–3 同步 |
| v0.3.5 | 2026-12-07 | CTP 原生异步风险备忘与架构 R14 / 有序事件总线；产品 Phase 2–3 可选串行规则自动化映射 |
| v0.3.4 | 2026-12-07 | 认证与加密设计；platform.db rev3（口令哈希 / PII 密文 / refresh） |
| v0.3.3 | 2026-12-07 | 产品与架构同步 `sys_*` 菜单 RBAC 与软删 |
| v0.3.2 | 2026-12-07 | 产品风险与待决项全部拍板（nanobind、vxe-table、旧仓不兼容等） |
| v0.3.1 | 2026-12-07 | 前端策略编辑与历史回测（Monaco + 沙箱 Worker） |
| v0.3.0 | 2026-12-07 | 数据存储与交互架构；根 README 合并原 docs 索引 |
| v0.2.x | 2026-12-07 | C++ 核心、`platform/`/`research/` 命名、Vue 前端与包结构 |
| v0.1.0 | 2026-12-07 | 首版产品与架构落库 |
