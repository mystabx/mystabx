/** Auto-generated from docs/<slug>/*.md — do not edit by hand. */
export type GeneratedDocFile = {
  name: string;
  file: string;
  title: string;
  content: string;
};

export const DOCS_DIR_COUNTS: { slug: string; count: number }[] = [
  {
    "slug": "brokers",
    "count": 1
  },
  {
    "slug": "marketdata",
    "count": 2
  },
  {
    "slug": "trading",
    "count": 1
  },
  {
    "slug": "risk",
    "count": 1
  },
  {
    "slug": "backtest",
    "count": 1
  },
  {
    "slug": "guides",
    "count": 1
  },
  {
    "slug": "examples",
    "count": 1
  },
  {
    "slug": "commands",
    "count": 1
  },
  {
    "slug": "config",
    "count": 1
  },
  {
    "slug": "api",
    "count": 1
  },
  {
    "slug": "topics",
    "count": 1
  },
  {
    "slug": "learn",
    "count": 1
  },
  {
    "slug": "playbook",
    "count": 1
  }
];

export const DOCS_ARTICLES: Record<string, Record<string, GeneratedDocFile>> = {
  "brokers": {
    "ctp-hongyuan": {
      "name": "ctp-hongyuan",
      "file": "ctp-hongyuan.md",
      "title": "宏源 CTP 对接说明",
      "content": "# 宏源 CTP 对接说明\n\n| 项 | 值 |\n| --- | --- |\n| 版本 | v0.6.6 |\n| 日期 | 2026-12-08（Asia/Shanghai） |\n| 状态 | 对接信息与配置占位；行情经 `mystabx-md-feed` → `server_api` WS（见 [ctp-md-ws.md](../marketdata/ctp-md-ws.md)） |\n| 渠道 | **宏源期货 CTP**（本阶段优先仿真；不含 SimNow） |\n\n配套：SDK 布局见 [../../third_party/ctp/README.md](../../third_party/ctp/README.md)；可入库模板见 [../../deploy/config/hongyuan.toml.example](../../deploy/config/hongyuan.toml.example)。\n\n## 1. 仿真 vs 实盘\n\n| | 仿真（`env_mode = \"sim\"`） | 实盘（`env_mode = \"live\"`） |\n| --- | --- | --- |\n| 用途 | 联调、回归、流程验证 | 真实资金交易 |\n| 前置 | 宏源仿真电信前置（见下表） | 以期货公司最新通知为准，**勿**与仿真混用 |\n| 配置 | `deploy/config/hongyuan.toml` / `*.local.toml` | 独立 profile / 独立本地文件 |\n| 凭证 | 仿真账号 + AppID + AuthCode | 实盘账号 + 对应授权；永不入库 |\n| 界面 | 常驻「仿真」徽章（`env_mode=sim`；即使 `source=ctp` 也是仿真） | 常驻「实盘」徽章；报单需显式确认 |\n\n仿真与实盘使用不同前置、密钥、会话对象与配置命名空间（见架构 §7）。\n\n## 2. 公开连接字段（可入库）\n\n以下为宏源**仿真**侧常用公开字段（以期货公司最新通知为准；变更时只改本地配置，不必改代码）：\n\n| 键 | 示例 / 说明 |\n| --- | --- |\n| `broker_id` | `3070` |\n| `md_front` | `tcp://101.230.79.235:32213`（行情 · 电信） |\n| `td_front` | `tcp://101.230.79.235:32205`（交易 · 电信） |\n| `env_code` | `hongyuan` |\n| `env_mode` | `sim`（仿真）或 `live`（实盘） |\n| `remark` | 如「宏源期货仿真 · 电信前置」 |\n\n备用 / 其他线路以前置通知为准；本仓库不固化多条线路表。\n\n## 3. 凭证字段（占位，勿提交真实值）\n\n| 键 | 环境变量（优先） | 说明 |\n| --- | --- | --- |\n| `user_id` | `MYSTABX_CTP_USER` | 柜台资金账号 |\n| `password` | `MYSTABX_CTP_PASSWORD` | 柜台口令 |\n| `app_id` | `MYSTABX_CTP_APP_ID` | 看穿式 / 终端认证 AppID |\n| `auth_code` | `MYSTABX_CTP_AUTH_CODE` | 授权码 |\n\n模板中一律写 `${MYSTABX_CTP_*}` 或空字符串。本机覆盖：\n\n```bash\ncp deploy/config/hongyuan.toml.example deploy/config/hongyuan.local.toml\n# 编辑 local 文件，或 export 上述环境变量\n```\n\n`deploy/config/*.local.toml` 已 gitignore，**禁止**提交。\n\n## 4. 与 SDK / 构建的关系\n\n- 头文件与合规 PDF：`third_party/ctp/`（可入库）\n- macOS frameworks（`macos-universal/lib/`）/ Linux `.so`（`linux-x86_64/lib/`）：本地放置，gitignore\n- 构建：`cmake -DMYSTABX_WITH_CTP=ON` 时 `gateway` 发现 SDK，并可生成 `mystabx-md-feed`；默认 `OFF` 仍可编 mock\n- 行情 WS：浏览器 `/ws/md`（经 `server_api`，无 Thost）；玉米主力默认见 `deploy/config/md.toml.example`（可改）\n\n## 5. 安全约定\n\n1. 不把真实账号、口令、授权码写入 example、文档正文或 git。  \n2. 不提交 `.env`、`*.local.toml`、含凭证的日志。  \n3. 实盘 profile 与仿真 profile 分文件；UI / API 消息携带 `env` 标识。\n"
    }
  },
  "marketdata": {
    "ctp-md-sse": {
      "name": "ctp-md-sse",
      "file": "ctp-md-sse.md",
      "title": "CTP 行情 SSE（遗留）",
      "content": "# CTP 行情 SSE（遗留）\n\n> **v0.6.6 起首页与主路径改为 WebSocket。** 请阅读 [ctp-md-ws.md](ctp-md-ws.md)。\n\nPython 开发桥仍可选提供 `GET /api/md/sse`（`event: tick`），合同字段与 tick JSON 与 WS `data` 一致。新集成请使用 `/ws/md`。\n"
    },
    "ctp-md-ws": {
      "name": "ctp-md-ws",
      "file": "ctp-md-ws.md",
      "title": "CTP 行情 WebSocket",
      "content": "# CTP 行情 WebSocket\n\n| 项 | 值 |\n| --- | --- |\n| 版本 | v0.6.13 |\n| 日期 | 2026-12-08（Asia/Shanghai） |\n| 状态 | 本机可跑：C++ `server_api`（Drogon）优先；否则 Python 桥。有 frameworks + `hongyuan.local.toml` + `mystabx-md-feed` 时 `source=ctp` / `md.mode=ctp`；**顶栏徽章与 `/api/health.env` 读 `hongyuan` 的 `env_mode` / `trading_env`（宏源仿真 ⇒ `sim` /「仿真」，勿因 `source=ctp` 标成实盘）**；否则 mock（徽章「仿真」、`env=sim`） |\n\n配套：宏源凭证见 [ctp-hongyuan.md](../brokers/ctp-hongyuan.md)。旧 SSE 路径仍可由 Python 桥提供，首页已切到 WebSocket。\n\n## 1. 目标\n\n浏览器通过 **WebSocket** 持续接收行情 tick。v0.6.9 起首页主视觉为 quant.land 风格库页；玉米主力报价以顶栏**次要芯片**展示（合约 / 最新价 / 模拟·实盘），不打断主布局。\n\n## 2. 端点\n\n| 类型 | 路径 | 说明 |\n| --- | --- | --- |\n| WS | `/ws/md?inst=c2705` | 行情主流（多合约逗号分隔） |\n| WS | `/ws?inst=…` | 别名 |\n| GET | `/api/md` | 合同摘要与默认玉米主力 |\n| GET | `/api/health` | 含 `md.mode` / `md.corn_main` |\n| GET | `/api/md/sse?inst=` | 遗留 SSE（Python 桥可选） |\n\n开发期经 Vite 代理：浏览器打开 `http://127.0.0.1:5173/`，`WebSocket` 连同源 `/ws/md?…` → `127.0.0.1:8080`。\n\n## 3. WebSocket 约定\n\n统一信封：\n\n```json\n{\"type\":\"tick\",\"env\":\"sim\",\"seq\":1,\"data\":{\"inst\":\"c2705\",\"last\":2197.0,\"bid1\":2196.0,\"ask1\":2198.0,\"vol\":12345,\"ts\":\"…\",\"source\":\"ctp\"}}\n```\n\n| type | 说明 |\n| --- | --- |\n| `hello` | 首包：`mode`（`mock` \\| `ctp`）、`inst`、`corn_main`、`note` |\n| `tick` | 行情；`data` 字段同下表 |\n| `ping` / `pong` | 服务端约 15s ping（Python）；客户端可发 `{\"type\":\"ping\"}` |\n\n| 字段 | 说明 |\n| --- | --- |\n| `inst` | 合约代码 |\n| `last` / `bid1` / `ask1` | 最新 / 买一 / 卖一；无效价可为 `null` |\n| `vol` | 成交量 |\n| `ts` | ISO-8601 时间戳 |\n| `source` | `mock` 或 `ctp` |\n| `seq` | 进程内递增序号 |\n\n断线：前端约 1.5s 重连；首版不做序号补发。\n\n## 4. 进程边界（无 Thost 进 server_api）\n\n```\nCTP MdApi OnRtnDepthMarketData\n  → mystabx-md-feed（gateway；链接 Thost；JSONL stdout）\n  → process pipe / 子进程 stdout\n  → server_api MdBridge（无 CTP 头文件）\n  → TickBus fan-out\n  → WS /ws/md\n  → Vue 顶栏次要报价芯片（主页 quant.land 风格布局）\n```\n\n`server_api` **禁止**链接 `thostmduserapi_se` / 包含 `ThostFtdc*.h`。凭证经环境变量传给 `mystabx-md-feed`（不放 argv）。\n\n## 5. 玉米主力（可改）\n\n默认写死在 `deploy/config/md.toml.example`：\n\n```toml\n[md]\ncorn_main = \"c2705\"\ndefault_inst = \"c2705\"\n```\n\n覆盖：`deploy/config/md.local.toml` 或 `MYSTABX_CORN_MAIN`。**禁止**提交 `*.local.toml` / 密钥。\n\n## 6. Mock vs CTP\n\n| 条件 | 行为 |\n| --- | --- |\n| 缺 frameworks **或** 缺 `hongyuan.local.toml` | mock，`source=mock` |\n| frameworks + local.toml + `mystabx-md-feed` + 非空账号口令 | CTP 子进程，`source=ctp` |\n| 资产不全 | 降级 mock，`hello.note` / health 说明原因 |\n\n写入或更新 `hongyuan.local.toml` 后必须**重启 API**。`./start.sh check` 打印 frameworks / local.toml / md-feed 就绪摘要（不含凭证）。\n\n```bash\ncmake -S . -B build -DMYSTABX_WITH_CTP=ON\ncmake --build build --target mystabx-md-feed server_api\n```\n\n`server_api` 需要本机 Drogon（`brew install drogon`）。缺 Drogon 时 `start.sh` 回退 Python 桥（同样提供 `/ws/md`）。\n\n## 7. 启动\n\n```bash\n./start.sh check\n./start.sh\n```\n\n- UI：`http://127.0.0.1:5173/`\n- WS：`ws://127.0.0.1:8080/ws/md?inst=c2705`\n- health：`http://127.0.0.1:8080/api/health`\n"
    }
  },
  "trading": {
    "overview": {
      "name": "overview",
      "file": "overview.md",
      "title": "交易闭环概览",
      "content": "# 交易闭环概览\n\n报单 → 风控 → 柜台回报 → 委托 / 成交 / 持仓核对。v1 优先仿真；详见产品设计 §10「交易」。\n\n仓库对应：`runtime/`、`gateway/`（Td）。\n"
    }
  },
  "risk": {
    "overview": {
      "name": "overview",
      "file": "overview.md",
      "title": "风控概览",
      "content": "# 风控概览\n\n盘前 Guardian：资金、限价带、手数、交易时段、重复单等。教程默认仿真。\n\n仓库对应：`risk/`。\n"
    }
  },
  "backtest": {
    "overview": {
      "name": "overview",
      "file": "overview.md",
      "title": "回测概览",
      "content": "# 回测概览\n\n历史数据、撮合假设、绩效指标与回测流程。目录骨架见 `engine/`。\n"
    }
  },
  "guides": {
    "local-start": {
      "name": "local-start",
      "file": "local-start.md",
      "title": "本机启动参考实现",
      "content": "# 本机启动参考实现\n\n1. 在仓库根执行 `./start.sh`（API `8080` + Vue `5173`）。  \n2. 打开 `http://127.0.0.1:5173/`（知识平台门户）。  \n3. 健康检查：`GET http://127.0.0.1:8080/api/health`。  \n4. 行情 WS：`ws://127.0.0.1:8080/ws/md?inst=c2705`。  \n\n停止：`./start.sh stop`。详见根目录 `README.md` 与 `start.sh`。\n"
    }
  },
  "examples": {
    "overview": {
      "name": "overview",
      "file": "overview.md",
      "title": "代码示例导读",
      "content": "# 代码示例导读\n\n优先浏览本仓库 `ui/`、`api/`、`marketdata/`、`gateway/` 模块结构；后续补充可克隆片段与模板。\n"
    }
  },
  "commands": {
    "start-sh": {
      "name": "start-sh",
      "file": "start-sh.md",
      "title": "start.sh 常用命令",
      "content": "# start.sh 常用命令\n\n```bash\n./start.sh          # 拉起本机 API + UI\n./start.sh stop     # 停止本栈\n./start.sh check    # 环境检查（若支持）\n```\n\n日志目录：`.run/logs/YYYY-MM-DD/`（Asia/Shanghai 日期）。\n"
    }
  },
  "config": {
    "overview": {
      "name": "overview",
      "file": "overview.md",
      "title": "配置指南概览",
      "content": "# 配置指南概览\n\n仿真 / 实盘 profile、前置地址、端口、凭证存放约定。凭证只用 `*.local.toml`，永不入库。\n\n参见 `deploy/config/hongyuan.toml.example` 与 [../brokers/ctp-hongyuan.md](../brokers/ctp-hongyuan.md)。\n"
    }
  },
  "api": {
    "rest-ws": {
      "name": "rest-ws",
      "file": "rest-ws.md",
      "title": "REST / WebSocket 合同摘要",
      "content": "# REST / WebSocket 合同摘要\n\n| 类型 | 路径 | 说明 |\n| --- | --- | --- |\n| GET | `/api/health` | 存活、版本、行情源 |\n| GET | `/api/docs` | 知识目录计数 |\n| GET | `/api/docs/{slug}` | 目录 md 列表 |\n| GET | `/api/docs/{slug}/{name}` | md 正文 |\n| GET | `/api/md` | 行情合同摘要 |\n| WS | `/ws/md?inst=` | 行情推送 |\n\n详情：[../marketdata/ctp-md-ws.md](../marketdata/ctp-md-ws.md)、[../architecture.md](../architecture.md)。\n"
    }
  },
  "topics": {
    "overview": {
      "name": "overview",
      "file": "overview.md",
      "title": "专题合集",
      "content": "# 专题合集\n\n编辑向阅读路径（入门、仿真→实盘、策略笔记）。权威产品 IA 见 [../product-design.md](../product-design.md) §10–§11。\n"
    }
  },
  "learn": {
    "overview": {
      "name": "overview",
      "file": "overview.md",
      "title": "系统学习",
      "content": "# 系统学习\n\n期货与 CTP 基础 → 参考实现架构 → 策略与风控概念。架构权威稿：[../architecture.md](../architecture.md)。\n"
    }
  },
  "playbook": {
    "overview": {
      "name": "overview",
      "file": "overview.md",
      "title": "搭建手册",
      "content": "# 搭建手册\n\n从零 → 本地跑通 → 仿真行情 / 交易 → 实盘前检查。与「搭建指南」单点教程互补；完整章节可对接会员权益。\n"
    }
  }
};
