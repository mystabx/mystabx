---
access: lite
---

# 架构文档

> 搭建手册默认入口。与仓库根权威稿 [architecture.md](../architecture.md) 同步；改架构请先改根文档，再同步本页。

| 项 | 值 |
| --- | --- |
| 版本 | v0.6.61（本文结构修订主线止于 v0.6.8；产品当前见 [changelog.md](../changelog.md)） |
| 日期 | 2026-12-09（Asia/Shanghai） |
| 状态 | 重建基线；C++ Drogon **`server_api`**（REST + WS，无 CTP 链接）+ Vue quant.land 风格首页（顶栏次要 WS 报价芯片）；CTP 仅在 `mystabx-md-feed`；无 Drogon/二进制时回退 Python 桥（同提供 `/ws/md`）；无 CTP 资产时 mock；`start.sh` 对已占用本栈端口先 stop 再重启；版本规则见 [versioning.md](../versioning.md) |
| 许可证 | 本仓库 **GNU AGPL-3.0**（根目录 `LICENSE`）；`third_party/` CTP 等随厂商要求 |
| 默认形态 | **Vue 3 浏览器界面 + 本机 C++ 后端进程，通过 REST + WebSocket 通信** |

配套示意：

- [assets/architecture-overview.svg](../assets/architecture-overview.svg) — 分层架构总览  
- [assets/marketdata-delivery.svg](../assets/marketdata-delivery.svg) — CTP 行情数据交付架构（§4.1.1）  
- [assets/marketdata-flow.svg](../assets/marketdata-flow.svg) — CTP 行情 tick 数据流转流程（§4.1.2）

![mystabx 分层架构总览：Vue 3 浏览器界面经 REST/WebSocket 对接本机 C++ 后端与 CTP 行情链路](../assets/architecture-overview.svg)

*图：分层架构总览（Presentation → API → Domain/Engine → Data）。根 README 同步嵌入本图与行情交付 / tick 流转图。*

## 1. 设计原则

1. **后端以 C++ 为主**：CTP 接入、行情、报单、风控、回测、配置全部在 C++；Vue 只负责呈现与人机交互。  
2. **界面与后端是两个进程**：浏览器进程运行 Vue；一个 C++ 后端进程提供 HTTP/WS API。两者之间只通过 REST / WebSocket 通信，没有进程内调用，也没有 ObjC++ 桥。  
3. **浏览器永不挡交易路径**：风控与报单在 C++ 内完成；浏览器断开、卡顿或刷新不影响后端会话与策略。  
4. **CTP 回调与 HTTP 工作线程隔离**：CTP 回调只入队、尽快返回；HTTP 处理函数不做阻塞式柜台调用，推送经有界队列交给 WS 发送。  
5. **仿真与实盘隔离**：不同前置、密钥、会话对象与配置命名空间；界面常驻环境标识。  
6. **单一操作者**：无用户表、无 RBAC、无登录体系；靠「只绑定回环地址」和操作系统文件权限作为边界。  
7. **可演进**：后端 API 形态天然支持远程访问与 Linux 托管；v1 不实现。

## 2. 分层

```
┌─────────────────────────────────────────────────────────┐
│  Presentation   Vue 3 + Vite + TypeScript（浏览器）        │
│                 行情 / 下单板 / 回测结果 / 设置 / 环境指示   │
└──────────────────────────┬──────────────────────────────┘
                           │  REST（查询 / 命令）
                           │  WebSocket（行情、回报推送）
┌──────────────────────────┴──────────────────────────────┐
│  API            C++ HTTP/WS 服务层（默认 Drogon，可替换）   │
│                 路由、JSON 序列化、WS 订阅与推送、静态文件    │
├─────────────────────────────────────────────────────────┤
│  Domain/Engine  C++ 模块                                  │
│  gateway │ marketdata │ risk │ runtime │ engine │ catalog │
├─────────────────────────────────────────────────────────┤
│  Data           SQLite（配置/审计/元数据）+ 文件（缓存/结果） │
│                 Hive Parquet 历史（data/history）+ CTP SDK   │
└─────────────────────────────────────────────────────────┘
```

### 2.1 Presentation（Vue 3，浏览器）

- **技术**：Vue 3 + Vite + TypeScript；建议目录 `ui/`。  
- **页面**：双壳同 `AppShell`——**门户**（知识目录 / docs 浏览）与 **后台**（量化演示：工作台、行情、交易台、组合、资讯、回测、策略、分析、设置、个人资料；见 product-design §12）。  
- **后台菜单**：代码内固定（`backendNavGroups`），不映射 `docs/<slug>/`。  
- **数据**：通过 REST 拉取快照与配置；通过 WebSocket 接收行情与订单回报。  
- **图表**：浏览器 Canvas/WebGL 图表库渲染；数据来自后端。  
- **约束**：不在前端实现任何风控或交易判断；前端校验只为体验，后端校验为准。  
- **开发模式**：Vite dev server 代理 `/api` 与 `/ws` 到后端，避免开发期 CORS。**生产模式**：`vite build` 产物由 C++ 后端托管，同源访问。

### 2.2 API 层（C++ HTTP/WS）

- 建议目录：`api/`。  
- **默认框架**：Drogon（C++ 异步 HTTP/WebSocket 框架，支持静态文件、路由、JSON）。可替换为 Crow、oatpp、Boost.Beast 等，只要满足「异步 HTTP + WebSocket + 静态文件」。  
- **职责**：  
  - REST：账户 / 持仓 / 委托 / 成交 / 资金快照，报单 / 撤单，配置读写，回测任务提交与结果查询，健康检查。  
  - WebSocket：行情订阅与推送、委托 / 成交回报、会话状态、回测进度。  
  - 序列化：JSON（v1）；若后续证明 JSON 成为瓶颈，可为高频行情通道换成二进制帧，但不作为 v1 前提。  
  - 线程边界：把领域层的事件从内部队列搬到 WS 连接上，按连接做合帧与背压。  
- **保持薄**：无业务规则；规则在 `risk/`、`runtime/`。  
- **不依赖 CTP 头文件**。

#### API 草案（示意，命名可调）

| 类型 | 路径 | 说明 |
| --- | --- | --- |
| GET | `/api/health` | 后端存活、版本、环境（仿真 / 实盘）；现含 `md` 行情源状态 |
| WS | `/ws/md?inst=` | **WebSocket** 行情推送（信封 `type/env/seq/data`）；详见 [ctp-md-ws.md](../marketdata/ctp-md-ws.md) |
| GET | `/api/docs` | 知识平台目录计数（`docs/<slug>/`） |
| GET | `/api/docs/{slug}` | 某侧栏目录的 markdown 列表 |
| GET | `/api/docs/{slug}/{name}` | 读取一篇 markdown 正文 |
| GET | `/api/md` | 行情合同摘要与默认玉米主力 |
| GET | `/api/md/history` | 历史 K 线 / tick（Parquet 优先；见 [history-data-read.md](../guides/history-data-read.md)） |
| GET | `/api/instruments` | 合约目录 |
| GET | `/api/account` | 资金快照 |
| GET | `/api/positions` | 持仓快照 |
| GET | `/api/orders` / `/api/trades` | 委托 / 成交 |
| POST | `/api/orders` | 报单（同步返回「已送出 / 风控拒绝」） |
| DELETE | `/api/orders/{id}` | 撤单 |
| GET/PUT | `/api/config/...` | 前置、风控参数、布局等 |
| POST | `/api/backtests` | 提交回测任务 |
| GET | `/api/backtests/{id}` | 回测进度与结果 |
| WS | `/ws` | 订阅行情 / 回报 / 状态 / 回测进度 |

WS 消息使用统一信封，例如 `{ "type": "tick" | "order" | "trade" | "session" | "backtest", "env": "sim", "seq": 123, "data": {...} }`；`seq` 用于断线重连后判断是否需要重新拉快照。

### 2.3 Domain / Engine（C++）

| 模块 | 职责 | 备注 |
| --- | --- | --- |
| `gateway/` | CTP Md/Td API 封装、登录、订阅、报撤单、重连 | 异步回调线程属 CTP；此处只做入队 |
| `marketdata/` | Tick/深度归一化、符号映射、向策略与 API 推送层分发 | 可内置 SPSC 有界队列 |
| `risk/` | 盘前 Guardian：限价带、手数、资金、时段、重复单等 | 报单前同步调用，失败返回原因码 |
| `runtime/` | 会话生命周期、仿真/实盘模式、策略实例编排 | 连接 gateway、risk、marketdata |
| `engine/` | 回测撮合、绩效统计、批量计算 | 可与实盘共享合约与部分风控语义 |
| `catalog/` | 合约、交易所、账户前置配置读写 | 对上 SQLite/文件 |
| `schemas/` | 共享 POD、REST/WS 消息结构、错误码 | 无 UI、无框架依赖 |

### 2.4 Data

- **SQLite**：账户前置配置、布局偏好、回测任务与摘要、操作审计；近端历史辅助库 `data/history_db/`。  
- **文件**：回测明细、日志、Vue 构建产物；近端 tick CSV（`data/ticks/`）。  
- **历史行情（Hive Parquet）**：本机 `data/history/{daily,minute1,minute5,tick}`（挂牌 `kind=listed` / 连续 `kind=continuous` + near-live `symbol=`）。只读、分区裁剪；**禁止**全表扫描。读取优先序与 `/api/md/history` 合同见 [guides/history-data-read.md](../guides/history-data-read.md)。  
- **元数据**：`data/meta/`（合约、主连片段、交易日历等）。  
- **CTP SDK**：官方库与头文件在 `third_party/`（许可证随厂商要求）。  
- **非目标**：云数据库、多租户 schema；C++ `server_api` 内嵌 Parquet 读取为远期项（当前由 Python / Vite 中间件提供 history）。

## 3. 进程与线程

### 3.1 v1 默认：一个 C++ 后端进程 + 浏览器

```
浏览器（Vue 3）
    ⇅  HTTP / WebSocket（本机回环，默认）
server_api（C++ 单进程，无 Thost）
├── HTTP/WS IO 线程（Drogon 事件循环）
├── MdBridge：读 mystabx-md-feed JSONL 管道或 mock
└── （远期）领域 / engine 工作线程

mystabx-md-feed（独立进程，gateway 构建）
├── CTP Md 回调线程（厂商）
└── JSONL → stdout（供 server_api 管道消费）
```

规则：

1. **`server_api` 不链接 CTP / 不含 Thost 头文件**；CTP 只在 `gateway` / `mystabx-md-feed`。  
2. **禁止**在 CTP 回调里做网络发送、磁盘 IO 或长时间持锁；只拷贝入队（md-feed 内写 stdout）。  
3. **禁止**在 HTTP/WS IO 线程里同步等待 CTP 或跑回测；回测提交到 `engine` 工作线程，进度经 WS 推送。  
4. 报单路径（远期）：浏览器 → REST → `api` → `runtime` → `risk` → `gateway`；同步返回「已送出 / 风控拒绝」，成交回报异步经 WS。  
5. 行情路径：CTP → `mystabx-md-feed` JSONL → `server_api` MdBridge → TickBus → WS → 浏览器。  
6. 每个 WS 连接有独立订阅过滤；浏览器消费慢时可丢弃可合并的中间行情，回报类消息不丢。

### 3.2 网络绑定与 CORS

- **默认绑定 `127.0.0.1`**，仅本机浏览器可访问。  
- 开发期：Vite dev server（如 `http://localhost:5173`）与后端（如 `http://127.0.0.1:8080`）不同源，优先用 Vite 代理；如需直连，后端只放行配置的开发源，不用 `*`。  
- 生产期：后端托管 Vue 静态产物，同源，无需 CORS。  
- 局域网访问（远期）：显式配置监听地址，并至少启用 HTTPS/WSS；v1 不做多用户认证，因此**不建议**对局域网开放。

### 3.3 何时考虑再拆进程

| 诱因 | 做法 |
| --- | --- |
| 回测重负载影响实时交易 | 独立 `mystabx-backtest` 进程，由后端调度 |
| 托管机无界面实盘 | 同一 C++ 后端部署到 Linux，浏览器远程访问（远期） |
| 多账户强隔离 | 每账户一后端进程（远期） |

由于浏览器与后端之间已经是网络边界，`marketdata` 的发布接口仍应面向「订阅者」抽象，不绑定具体 WS 实现，便于日后增加其他消费者。

## 4. 关键路径示意

### 4.1 行情

```
CTP Md 回调线程（mystabx-md-feed）
    → OnRtnDepthMarketData（拷贝 → JSONL stdout，尽快返回）
    → process pipe → server_api::MdBridge
    → TickBus fan-out
    → WS /ws/md JSON 信封
    → WebSocket → Vue 行情卡片 / 表
```

要点：CTP 不进 `server_api`；回调线程不做浏览器网络发送；丢包策略显式（界面允许合帧丢中间值，策略侧另议）。

下面两张图**按当前代码绘制**（`gateway/src/md_feed_main.cpp`、`api/src/md_bridge.cpp`、`api/src/md_bus.cpp`、`api/src/md_ws.cpp`、`ui/src/App.vue`，以及回退桥 `api/dev_server.py` + `api/md/`），不是纯设计稿。合同细节见 [ctp-md-ws.md](../marketdata/ctp-md-ws.md)。

#### 4.1.1 数据交付架构

![CTP 行情数据交付架构：宏源 CTP 前置 → mystabx-md-feed（JSONL stdout）→ 匿名管道 → server_api MdBridge → TickBus → MdWsController → WebSocket /ws/md → Vite 代理 → 浏览器 Vue 3 首页卡片](../assets/marketdata-delivery.svg)

*图：CTP 行情数据交付架构（v0.6.8）。三个进程边界：`mystabx-md-feed`（唯一链接 Thost）、`server_api`（Drogon，由它 fork + execl 拉起 md-feed 子进程）、浏览器。进程之间分别是匿名管道（JSONL）与 WebSocket（JSON 信封）。虚线为 mock 行情源与回退路径。*

| 环节 | 代码位置 | 进程 / 线程 | 说明 |
| --- | --- | --- | --- |
| CTP 回调 → JSONL | `gateway/src/md_feed_main.cpp` `MdFeedSpi::OnRtnDepthMarketData` | `mystabx-md-feed` · CTP Md 回调线程 | 回调内序列化一行 JSON，`out_mu_` 加锁写 stdout 并 flush；无效价写 `null` |
| 管道 → 解析 | `api/src/md_bridge.cpp` `MdBridge::ctp_reader_loop` | `server_api` · MdBridge worker 线程 | `read` 管道、按 `\n` 切行、jsoncpp 解析；缺 `source` / `ts` 时补齐 |
| mock 行情源 | `MdBridge::mock_loop` | 同一 worker 线程 | 缺 CTP frameworks / `hongyuan.local.toml` / md-feed 或凭证为空时启用，约 600ms 一 tick |
| 发布 | `api/src/md_bus.cpp` `TickBus::publish` | 调用方线程（worker） | `seq += 1`、更新 `latest_[inst]`、复制订阅者表后在锁外**同步**逐个回调 |
| WS 推送 | `api/src/md_ws.cpp` `MdWsController` | Drogon 事件循环 / 调用方线程 | 新连接先发 `hello` + latest 快照再订阅；按连接合约过滤；`conn->send` 信封 `type/env/seq/data` |
| 前端 | `ui/src/App.vue` | 浏览器 | `new WebSocket("/ws/md?inst=…")` → `JSON.parse` → `tick` ref → 顶栏次要报价芯片（quant.land 风格库页主布局） |

#### 4.1.2 tick 数据流转流程

![CTP 行情 tick 数据流转：回调 → 序列化 → 管道 → 读取解析 → TickBus 发布 → 过滤封装 → WS 发送 → 前端接收、存状态、渲染；附连接建立、断线重连与背压说明](../assets/marketdata-flow.svg)

*图：CTP 行情 tick 数据流转流程（v0.6.8）。左侧 ①–⑧ 为主路径；右侧 A 为连接建立与断线重连，B 为背压与边界情况；左下为一条 tick 在各环节的数据形态。*

**实现与设计的差距（如实记录）**：

- §1.4 与 §3.1 规则 6 写的「推送经有界队列交给 WS 发送」「慢客户端可丢弃可合并的中间行情」，**C++ 主路径尚未实现**：`TickBus` 是进程内回调 fan-out，不是队列，没有丢弃或合帧逻辑。只有 Python 回退桥 `api/md/bus.py` 为每个订阅者维护 `queue.Queue(maxsize=256)`，满时丢最旧。  
- 架构原则「禁止在 CTP 回调里做 … 磁盘 IO 或长时间持锁；只拷贝入队」：md-feed 回调内直接序列化并写 stdout，若管道缓冲写满，写操作可能阻塞 CTP 回调线程。  
- §4.4 写的「指数退避重连」：前端实际为固定 1.5s 重连；重连后服务端重发 `hello` + latest 快照，首版不做按 `seq` 补发。  
- md-feed 子进程退出（管道关闭）时，`server_api` 只记录日志，不自动重启子进程或降级 mock。  

### 4.2 报单

```
Vue 下单板确认
    → POST /api/orders
    → api 解析校验 → runtime::submit
        → risk::check（同步）—— 失败则返回拒因，不写柜台
        → gateway::ReqOrderInsert
    → HTTP 响应「已送出 / 风控拒绝」
    … 异步 …
    → CTP Td 回报 → gateway 入队 → runtime 更新订单状态机
    → api WS 推送 order / trade → Vue 委托/成交/持仓刷新
    → catalog/审计落库（异步或批量）
```

要点：风控在发往 CTP **之前**且在 C++ 内；柜台拒绝与风控拒绝分开展示。浏览器重复点击需用客户端请求 ID 做幂等，后端去重。

### 4.3 回测（研究界面在 Vue，计算在 C++）

```
Vue 配置标的/区间/资金/策略参数
    → POST /api/backtests
    → engine 后台跑（读历史、撮合、统计）
    → WS 推送进度
    → GET /api/backtests/{id} → 结果页（权益曲线、回撤、成交列表）
```

无 Python 笔记本；若需脚本化，远期再议后端策略表达式或外部 CLI，不在 v1。

### 4.4 断线重连

```
浏览器检测 WS 断开 → 显示「后端连接中断」
    → 指数退避重连
    → 重连成功 → REST 拉全量快照（持仓、委托、订阅行情最新值）
    → 继续接收增量推送（按 seq 丢弃过期）
```

## 5. 仓库目录树（骨架已落盘）

```
mystabx/
├── README.md
├── start.sh                     # 本机启动：api → ui；--with-gateway 可选；stop/help/check
├── LICENSE                      # GNU AGPL-3.0（全文）
├── .gitignore
├── docs/
│   ├── product-design.md
│   ├── architecture.md          ← 权威稿（本页同步）
│   └── assets/
│       ├── architecture-overview.svg
│       ├── marketdata-delivery.svg   # CTP 行情数据交付架构
│       └── marketdata-flow.svg       # CTP 行情 tick 数据流转流程
├── ui/                          # Vue 3 + Vite + TypeScript（最小可跑：health 页）
│   ├── src/
│   ├── index.html
│   ├── package.json
│   ├── vite.config.ts
│   └── README.md
├── api/                         # 目标：C++ HTTP/WS（Drogon）；现含 Python 开发桥接
│   ├── include/
│   ├── src/
│   ├── dev_server.py            # 本机 /api/health 薄服务（stdlib）
│   └── README.md
├── gateway/                     # CTP 接入；目标名 mystabx-gateway（无 ctp- 前缀）
│   ├── include/
│   ├── src/
│   ├── CMakeLists.txt
│   └── README.md
├── marketdata/
├── risk/
├── runtime/
├── engine/
├── catalog/
├── schemas/
├── third_party/                 # CTP SDK（ctp/include 可入库；macos-universal / linux-x86_64 本地）
├── deploy/                      # 宏源等配置模板（*.example；*.local.toml gitignore）
├── brand/                       # 图标、字标、AppIcon 尺寸包、AccentColor
├── cmake/                       # C++ 构建辅助（实现阶段选定）
└── tests/                       # C++ 单测 / API 冒烟 / 前端测试（实现阶段）
```

说明：v0.6.1 起按上表落盘**目录骨架与约定占位**；v0.6.2 起补充 `third_party/ctp` 头文件与宏源对接文档/模板、`brand/appicon` 与 `brand/accent`；v0.6.3 起根目录 `start.sh` 串联本机栈；v0.6.4 起 `start.sh` 可在缺少 C++ 二进制时用 `api/dev_server.py` 启动，并在缺少 `ui/node_modules` 时自动 `npm install`；v0.6.5 起 Python 桥提供行情推送与玉米主力卡片；v0.6.6 起 C++ `server_api`（Drogon）提供 REST + `/ws/md`，CTP 仅经 `mystabx-md-feed` 管道，Vue 首页改 WebSocket；v0.6.7 起再次 `./start.sh` 若端口已被本栈占用则先 `stop` 再重启；v0.6.9 起 Vue 首页改为 quant.land / quants.md 风格库页，WS 行情收为顶栏次要芯片；v0.6.10 起补齐居中页脚、顶栏环境芯片与主题切换、MYSTABX 像素标题与 wordmark 品牌（去掉底部 Follow 浮动胶囊）。旧 Swift / Xcode / 进程内桥路径已从工作区移除，不再作为目标布局。

### 5.1 本机启动（`start.sh`）

开发期推荐顺序与默认端口（与 §3.2 / `ui/vite.config.ts` 代理一致）：

1. **api** — 优先 `server_api`（C++ Drogon）；否则 `python3 api/dev_server.py`，默认 `http://127.0.0.1:8080/`，健康检查 `GET /api/health`，行情 `WS /ws/md`  
2. **ui** — Vite，默认 `http://127.0.0.1:5173/`（代理 `/api`、`/ws` → 8080）；缺依赖时自动 `npm install`  
3. **gateway** — `mystabx-gateway` INTERFACE；`MYSTABX_WITH_CTP=ON` 且有 SDK 时可构建 `mystabx-md-feed`（供 `server_api` / Python 管道消费）。`--with-gateway` 仍要求独立 gateway 可执行文件（若尚未落地则报错）  

```bash
./start.sh check    # 只检查依赖 / API 桥接 / UI 就绪（不拉起进程）
./start.sh          # 启动 api → ui；若本栈已占端口则先 stop 再重启
./start.sh stop     # 结束 .run/pids 记录的子进程（及可识别的 api/ui 孤儿）
```

启动前会检查 `.run/pids` 与 8080/5173 监听进程：若可识别为 `server_api` / `api/dev_server.py` / Vite（本仓库 `ui`），则复用与 `./start.sh stop` 相同的清理路径后再拉起；**不会**杀掉无关进程（仍报 `already in use (not mystabx)`）。日志按 Asia/Shanghai 日期写入 `.run/logs/YYYY-MM-DD/`（目录已 gitignore）。Python 桥接为无 Drogon/`server_api` 时的回退，**不是** v1 引擎语言；C++ `server_api` 为默认优先路径（见 §10）。

## 6. 技术选型

| 问题 | 选择 | 理由 |
| --- | --- | --- |
| 界面 | Vue 3 + Vite + TypeScript，浏览器运行 | 用户已确定；开发效率高、跨系统、图表与布局生态成熟 |
| 界面 ↔ 后端 | REST（查询 / 命令）+ WebSocket（推送） | 标准浏览器能力；查询与实时流分开 |
| API 框架 | Drogon（默认，可替换） | C++ 原生异步 HTTP/WS，性能好，可托管静态文件 |
| 引擎语言 | C++17+ | CTP、低延迟、回测算力；日后可部署 Linux |
| 部署 | 本机 C++ 单进程 + 浏览器 | 简单；后端托管前端时同源 |
| 消息格式 | JSON（v1） | 易调试；高频通道可远期换二进制 |
| 本地库 | SQLite | 单机配置与审计足够 |
| 期货配色 | 红涨绿跌 | 国内习惯；见产品设计 |

### 已拒绝 / 延后的替代

| 方案 | 结论 | 原因 |
| --- | --- | --- |
| Swift / AppKit 原生客户端 | 拒绝（v0.5.0 方案，已被取代） | 用户确定改用 Vue 3 + 浏览器；原生客户端绑定 Apple 平台 |
| ObjC++ / Swift ↔ C++ 桥 | 删除 | 浏览器与后端经 HTTP/WS 通信，不再需要进程内桥 |
| Python Studio / Jupyter 一等研究栈 | 拒绝 | 运维与依赖重；v1 研究闭环由 Vue 调 C++ 完成 |
| 只有 Vue、无 C++ 引擎 | 拒绝 | 行情、交易、风控、回测必须在 C++ 后端 |
| Tauri 桌面打包 | 延后（可选） | 远期若需要桌面壳，可用 Tauri 包同一套 Vue，仍对接 C++ API |
| Electron | 延后 | 体积与内存较重，非必要 |
| Qt 作为主界面 | 拒绝 | 用户确定 Web 前端 |
| 多租户 RBAC | 拒绝 | 超出单操作者范围 |

## 7. CTP 与环境

- **异步模型**：所有 Td/Md 回调按厂商线程模型入队；`gateway` 是唯一直接依赖 CTP 头文件的模块（理想状态）。  
- **SDK 布局**：官方头文件与合规文件在 `third_party/ctp/`；macOS frameworks 放 `macos-universal/lib/`（官方包为 `x86_64`+`arm64` universal，故不用 `macos-arm64`）；Linux `.so` 放 `linux-x86_64/lib/`（均 gitignore）。构建选项 `MYSTABX_WITH_CTP`（默认 OFF）。详见 [../third_party/ctp/README.md](../../third_party/ctp/README.md)。  
- **宏源对接**：公开前置与凭证键见 [ctp-hongyuan.md](../brokers/ctp-hongyuan.md)；可入库模板 `deploy/config/hongyuan.toml.example`；本机 `*.local.toml` 不入库。本阶段优先宏源仿真，不含 SimNow。  
- **SimNow / 宏源仿真 / 实盘**：分配置 profile；所有 REST 响应与 WS 消息携带环境标识；界面常驻环境徽章；行情源类型写入审计。  
- **结算与登录状态机**：由 `runtime` 统一，Vue 只渲染状态。  
- **实盘操作确认**：实盘 profile 下的报单在界面做显式确认，后端仍以环境门闩校验。

## 8. 风控（Guardian）边界

v1 建议规则类别（实现可裁剪）：

- 价格偏离最新价 / 涨跌停带  
- 单笔与累计手数上限  
- 可用资金与保证金粗检  
- 非交易时段拦截  
- 撤单频率 / 重复报单  
- 环境门闩：实盘 profile 需显式确认  

风控全部在 C++ 后端执行；前端只能查看与修改规则配置，不能绕过。

## 9. 远期（非 v1）

- C++ 后端部署到 Linux 托管机，浏览器远程访问（需补 HTTPS/WSS 与访问控制）  
- Tauri 桌面打包 Vue 界面  
- 高频行情二进制 WS 帧  
- 独立回测进程  
- `brand/` 完整视觉规范与图标集  

## 10. 实现顺序建议

1. ~~骨架：本机 `/api/health` + Vue 3 页面连通（开发代理）~~（v0.6.4）
1b. ~~行情 SSE 桥 + 首页玉米主力卡片~~（v0.6.5）  
1c. ~~C++ `server_api`（Drogon）+ `/ws/md` + 首页切 WebSocket；CTP 仅 md-feed 管道~~（v0.6.6）  
1d. ~~Vue 首页 quant.land / quants.md 风格库页；WS 行情收为顶栏次要芯片~~（v0.6.9）  
1e. ~~首页页脚 / 顶栏环境芯片与主题 / MYSTABX 像素标题与 wordmark~~（v0.6.10）  
2. `gateway` Td 仿真登录 / 报撤单 → WS 回报到 Vue  
3. REST 报撤单 + `risk` 盘前检查 + WS 回报 → 交易闭环  
4. `catalog` + SQLite 配置  
5. `engine` 回测最小闭环 + Vue 结果页  
6. 生产构建：后端托管 Vue 静态产物  

## 11. 相关文档

- [产品设计 §10–§12](../product-design.md#10) — 产品定位与门户侧栏 / 首页发现区 / **后台固定侧栏**；命名：门户 vs 后台  
- [versioning.md](../versioning.md) — 产品 x.y.z 版本规则  
- [changelog.md](../changelog.md) — 每次 z 的变更明细  
 
- [ctp-hongyuan.md](../brokers/ctp-hongyuan.md) — 宏源 CTP 对接字段与凭证约定  
- [ctp-md-ws.md](../marketdata/ctp-md-ws.md) — 行情 WebSocket 合同、玉米主力、mock/CTP 降级  
- [assets/marketdata-delivery.svg](../assets/marketdata-delivery.svg) · [assets/marketdata-flow.svg](../assets/marketdata-flow.svg) — CTP 行情数据交付架构 / tick 流转流程  
- [../third_party/ctp/README.md](../../third_party/ctp/README.md) — SDK 安装与 CMake  
- [../gateway/README.md](../../gateway/README.md)  
- [../brand/README.md](../../brand/README.md)  
- [../README.md](../../README.md)  
