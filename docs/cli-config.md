# mystabx C++ 工具 CLI / 配置约定（CLI11）

| 项 | 内容 |
|---|---|
| 文档版本 | v0.1.4 |
| 日期 | 2026-12-07（Asia/Shanghai） |
| 状态 | 设计规划；落地以 [架构设计](./architecture.md) 进程与配置面为准 |
| 配套文档 | [架构 · §3/§4/§17](./architecture.md) · [产品设计 · 分期](./product-design.md#10-分期路线图) · [认证与加密](./auth-security.md) · [仓库说明](../README.md) |
| 外部参考 | openctp / ctporder（ctpcmd）对 CLI11 的工程用法摘要（**非**产品对标、**不**宣称 mystabx = ctporder）：[微信文章](https://mp.weixin.qq.com/s/v2TFhr-TQqKNG8nefVBOZw)；源码树参考 [openctp ctpcmd](https://github.com/openctp/openctp/tree/master/tools/ctpcmd/ctpcmd) |

> 本文只抽取**可复用到 mystabx 平台 C++ 二进制**的配置 / CLI 能力映射，不复制推广话术。  
> mystabx 身份不变：Python 研究 + C++ `platform`（引擎 / Runtime / Gateway）+ Vue；CLI 是运维与联调面，不是第二套交易权威。

---

## 1. 为何纳入（问题 → 平台落点）

`mystabx-gateway`、`mystabx-runtime`、回测 / catalog CLI、以及未来的 `mystabx` / `platform` 运维入口，都需要统一解决：

| 诉求 | 若手写 argc/argv | mystabx 约定 |
|---|---|---|
| 多来源配置 | 自写 `getenv` + 优先级易错 | CLI11：`CLI > env > 默认值`；可选 INI |
| 运维子命令 | 嵌套 if-else 难维护 | `add_subcommand` + callback |
| 帮助 / 版本 | 文档与代码易漂移 | 自动 `-h/--help`、`--help-all`、`-v/--version` |
| 脚本可观测 | 随意 `exit(1)` | `CLI::ParseError` → `app.exit(e)` 稳定退出码 |
| 跨平台轻依赖 | Boost.Program_options 过重 | **header-only** CLI11（C++11+，无额外库） |
| 密钥暴露 | `--password` 进进程列表 | **禁止**：柜台/工具口令只走环境变量或密钥文件 |

**边界：** 这是对 **mystabx 自有二进制** 的工具链约定，不是把平台做成 ctporder 克隆，也不替代 Monitor / Vue 交易台权威路径。

---

## 2. 能力映射（外部实践 → mystabx）

### 2.1 选项 + 环境变量（`envname`）与优先级

| 能力 | 约定 |
|---|---|
| 绑定 | 同一选项可同时声明 CLI flag 与 `envname("MYSTABX_…")` |
| 优先级 | **命令行 > 环境变量 > 代码默认值**；再下层才是可选配置文件键（见 §2.5） |
| 必填 | `required()`：CLI 与 env（及已启用的配置文件）均未提供则解析失败并退出 |
| 命名 | 平台前缀 `MYSTABX_`；Gateway 通道类可用 `MYSTABX_CHANNEL` / `MYSTABX_GATEWAY_*`，避免与 CTP 第三方工具的 `CTPCMD_*` 混用 |

示意（规划，非冻结 API）：

```text
--channel / MYSTABX_CHANNEL
--user    / MYSTABX_TD_USER          # 若工具需柜台身份；UI 登录口令不走此路径
--config  / MYSTABX_CONFIG           # 指向 sim.toml / brokers 类配置
--flowpath / MYSTABX_FLOWPATH        # Gateway 流文件目录等
```

密码见 §2.7：**不要**提供长期 `--password` argv 作为推荐路径。

### 2.2 子命令（交易 / 运维工具形态）

面向 **运维与联调 CLI**（非 Vue 主路径）时，可规划子命令风格，例如：

| 子命令族 | 用途 | 落点进程 / 目标 |
|---|---|---|
| `query_account` / `query_position` / `query_trade` / `query_order` | 仿真联调对账 | 经 Runtime/Monitor 或受控 Gateway 侧工具；**不**绕过 Guardian 写实盘 |
| `buy` / `sell` / `cancel` | 脚本化仿真意图（Phase 2+ 可选） | 意图仍须进 Runtime + Guardian；CLI 不是权威写者 |
| `subscribe` | 行情/事件订阅调试 | Gateway mock / 诊断工具 |
| `doctor` / `health` / `dump-config` | 启停邻接运维 | `start.sh` 邻接、`mystabx-runtime` / gateway 诊断 |
| `backtest` / `catalog` | 研究侧批任务入口 | `platform/backtest`、`platform/catalog` CLI |

实现要点（规划）：

- `add_subcommand` + `callback` 设置业务枚举 / 派发；顶层可 `require_subcommand(1)`（纯守护进程入口除外）。  
- 若需要「类自然语言」尾部参数（如 `buy open 1 lot of SHFE.ag2701 at 10000`），子命令须 `allow_extras()`，由业务层再解析；**默认关闭**，仅明确支持 NL-ish 语法的工具启用。  
- **禁止** CLI 子命令直接在解析回调里做 CTP 同步阻塞业务；下单热路径仍遵守架构 R1/R2/R14。

### 2.3 自动帮助与版本

| Flag | 行为 |
|---|---|
| `-h,--help` | 当前命令选项与子命令摘要 |
| `--help-all` | 展开全部子命令帮助（运维排障） |
| `-v,--version` | 打印二进制版本（与构建 `MYSTABX_VERSION` / git describe 对齐） |

新增选项只改 `add_option` / 子命令注册，帮助随库生成，避免手写帮助漂移。

### 2.4 ParseError → 退出码

```text
try { app.parse(argc, argv); }
catch (const CLI::ParseError& e) { return app.exit(e); }
```

| 场景 | 期望 |
|---|---|
| 缺必填、未知子命令、类型错误 | 非 0 退出；stderr 含可读错误（可附简短帮助） |
| 脚本 / CI / `start.sh` 邻接 | 用 `$?` / 进程退出码判定，不靠解析 stdout 文本 |
| 业务失败（柜台拒单、IPC 断） | 使用**独立**业务退出码约定，与 CLI 解析失败区分（实现期冻结表） |

### 2.5 可选 INI / 配置文件

CLI11 可作为「配置框架」：除 argv/env 外，支持 INI 等配置源。mystabx 规划：

| 层 | 格式 | 说明 |
|---|---|---|
| 进程主配置 | `deploy/config/hongyuan.toml.example`（宏源仿真）与可选 `sim.toml` | 通道、IPC、Monitor、风控；**权威业务配置** |
| 本机凭证覆盖 | `deploy/config/*.local.toml`（gitignore）或 `MYSTABX_CTP_USER` / `MYSTABX_CTP_PASSWORD` | **禁止**把口令写入可入库 example |
| 工具侧覆盖 | CLI / env / 可选 INI | 运维单次覆盖前置、路径、日志级别 |
| 定制格式 | JSON 等 | 仅当工具确需；不引入第二套与 TOML 冲突的权威源 |

优先级建议（工具二进制）：**CLI > env > 显式 `--config` 文件键 > 内置默认**。  
宏源 example 为当前优先仿真配置面；`sim.toml` 可作历史骨架。CLI11 文件支持用于**工具与启动邻接**，避免两套互相覆盖无审计。

### 2.6 依赖与跨平台

| 项 | 约定 |
|---|---|
| 库 | **CLI11**，header-only；可 vendoring 单头 `CLI.hpp` 或 CMake `FetchContent` |
| 标准 | 与 `platform/` 一致（C++20 工程内可用；库本身 C++11） |
| 目标 OS | Windows / Linux / macOS 工具链可编；**交易机部署优先级仍以架构为准**（Linux 优先） |
| 禁止默认引入 | Boost.Program_options、gflags 作为平台工具默认解析栈（过重或缺子命令） |

### 2.7 密钥：环境变量 / 文件，禁止 argv

| 必须 | 禁止 |
|---|---|
| CTP/工具口令、Broker 密码：`envname` 或 `data/secrets/` 密钥文件（见 [认证与加密](./auth-security.md)） | 推荐路径使用 `--password=...`（进程列表、shell history 暴露） |
| 文档与 example 只展示 `export MYSTABX_…=` | 把真实口令写入仓库、日志、审计明文 |
| CI 用密钥注入 / mock | 在 argv 示例里写死仿真真密码 |

若调试必须提供一次性口令 flag：须标为 **unsafe / 仅本地**，默认关闭，且不得出现在开源 example 的推荐命令里。

---

## 3. 目标二进制与目录落点

| 二进制 / 入口（规划名） | CLI11 用途 | 目录 |
|---|---|---|
| `mystabx-gateway` | 通道、前置、flowpath、日志；子命令偏 `doctor`/前台模式 | `platform/gateway` |
| `mystabx-runtime` | Monitor bind、配置路径、模式 `sim`；运维子命令 | `platform/runtime` |
| `mystabx` / `platform` 聚合 CLI（远期） | 统一 `doctor`、`query_*`、仿真意图子命令门面 | 新建 `platform/cli` 或 `platform/tools`（实现期定） |
| backtest / catalog 工具 | 批任务参数、snapshot、缺口报告 | `platform/backtest`、`platform/catalog` |
| `start.sh` 邻接 | 调用上述二进制；依赖稳定退出码与 env | 仓库根 |

**权威不变：** 订单/持仓/资金单写者仍在 Runtime；CLI 只发意图或只读查询。Gateway 仍是唯一链 CTP 的进程。

---

## 4. 与分期的关系

| 阶段 | CLI / 配置交付（规划） |
|---|---|
| Phase 0–1 | 约定本文档；gateway/runtime/backtest 入口统一 CLI11 解析骨架；`--help`/`--version`；env 绑定非密钥配置 |
| Phase 2 | SimNow 联调：`query_*`、可选受控 `buy`/`sell`/`cancel`（经 Guardian）；ParseError 退出码进脚本；密钥仅 env/文件 |
| Phase 3 | 机构运维：`doctor`/配置转储、INI/TOML 工具覆盖、聚合 `platform` CLI；Windows 工具链按需 |
| Phase 4 | Live 相关 flag 受双闸约束；CLI 不得提供绕过准入的快捷方式 |

产品叙事与可选「脚本串行自动化」见 [产品设计 Phase 2–3](./product-design.md#10-分期路线图)；异步吸收见 [ctp-async-risks.md](./ctp-async-risks.md)。

---

## 5. 验收判据（文档级，实现期可编号进架构）

| ID | 判据 | 期望 |
|---|---|---|
| C1 | 同选项同时设 CLI 与 env | CLI 覆盖 env |
| C2 | 必填项两者皆空 | 非 0 退出，stderr 可诊断 |
| C3 | `-h` / `-v` | 无需手写 printf 帮助主路径 |
| C4 | 未知子命令 / 缺 subcommand（若 require） | ParseError 路径，稳定退出码 |
| C5 | 推荐 example 与文档 | **无** `--password` 明文 argv；口令仅 env 或 secrets 文件 |
| C6 | `platform/engine` 测试 | 不因引入 CLI11 工具目标而链接 CTP |
| C7 | 发单类子命令 | 无法绕过 Guardian；无 live 双闸时拒绝 live |

---

## 6. 非目标

| 非目标 | 说明 |
|---|---|
| 宣称 mystabx = ctporder / ctpcmd | 仅借鉴配置/CLI 模式 |
| 用 CLI 替代 Vue 监控台 / Monitor | CLI 是运维与联调补充 |
| 在 CLI 解析回调中做重计算或堵 CTP 回调 | 违背 R2/R11/R14 |
| 强制所有 Python 入口改用 CLI11 | 研究侧仍用 Python/`typer`/`argparse` 等；本文约束 **C++ `platform` 工具** |
| 默认启用 NL-ish `allow_extras` 下单语法 | 可选能力；默认结构化选项更可测 |

---

## 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v0.1.2 | 2026-12-07 | CTP 网关目录改为 `platform/ctp-gateway` |
| v0.1.3 | 2026-12-07 | 可执行文件/目标改回 `mystabx-gateway`（目录仍为 `platform/ctp-gateway`） |
| v0.1.4 | 2026-12-07 | CTP 网关目录改回 `platform/gateway`；可执行文件仍为 `mystabx-gateway` |
| v0.1.1 | 2026-12-07 | 宏源仿真 `hongyuan.toml.example` + 本地 `*.local.toml`/env 凭证；明确不含口令入库 |
| v0.1.0 | 2026-12-07 | 首版：从 CLI11/ctporder 实践映射 mystabx 平台工具配置与 CLI 约定；交叉链接架构/产品/认证 |
