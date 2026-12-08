# mystabx

**面向所有人的期货量化系统搭建知识平台**，聚焦国内期货市场（CTP）：任何人都可以在这里浏览、学习并动手搭建期货量化交易系统。本仓库是平台下的**开源参考实现**（Vue 3 浏览器界面 + C++ `server_api`（Drogon，REST / WebSocket）+ CTP `mystabx-md-feed`），交易能力作为可搭建的内容与参考示例，而不是只给本人使用的交易软件。

**当前状态（v0.6.25，2026-12-08，Asia/Shanghai）**：重建阶段已落盘目录骨架、宏源 CTP SDK/配置模板与品牌资源；根目录 `start.sh` 可拉起本机最小栈。优先 C++ Drogon **`server_api`**（REST + **`/ws/md`**，不链接 Thost）；无二进制时回退 Python 桥。Vue 首页为 quant.land / quants.md 风格布局；浅色页底为极淡浅蓝柔和渐变；顶栏始终 sticky 常显，离开页顶后半透明毛玻璃；favicon 为 BX + 红笔触字母标；hero 左右分栏 +「国内期货市场（CTP）」文案与风险声明；侧栏竖线、顶栏双横线、页脚与侧栏用户区上方细横线已去掉。**侧栏已按 §10.1 落地**（首页 / 浏览〔柜台接入、行情、交易、风控、回测、搭建指南、代码示例、命令、配置、接口约定、专题〕/ 学习〔系统学习、社区规划中、搭建手册 Ebook〕）；Upgrade & guide 打开会员升级弹层（Lite/Pro/Pro+/Ultra、包月/年费、每日签到积分、结算兑折扣/券 stub）。顶栏环境芯片按宏源 `env_mode` / `trading_env` 显示 **仿真**/实盘（CTP 仿真前置 ≠ 实盘）。CTP 行情 WebSocket 仍订阅玉米主力。端口已被本项目栈占用时，`./start.sh` 会先按 `stop` 清理再重启，不会误杀无关进程。

## 默认形态（一句话）

**浏览器里的 Vue 3 界面，通过 REST + WebSocket 对接本机（或局域网）C++ 后端；行情、交易、风控与回测核心全部在 C++。**

**产品定位**：知识平台（公开只读的目录式内容：首页 / 浏览 Browse / 学习 Learn）为主；侧栏按 mystabx 实际功能命名（柜台接入、行情、交易、风控、回测、搭建指南、代码示例、命令、配置、接口约定、专题等）。参考实现（上面的 Vue 3 + C++ + CTP 栈）是平台上可学习、可本地运行的示例。参考实现运行时为单操作者本机，不代表平台只服务一个人。详见 [docs/product-design.md](docs/product-design.md) §1 与 §10。

## 技术栈（规划）

| 层 | 选型 |
| --- | --- |
| 界面 | Vue 3 + Vite + TypeScript，运行在浏览器；目录 `ui/` |
| API 层 | C++ 提供 REST（查询 / 命令）+ WebSocket（行情推送、委托 / 成交回报）；默认建议 **Drogon**，可替换 |
| 引擎 | C++17+：CTP 网关、行情、下单、风控、回测、配置目录 |
| 本地数据 | SQLite（配置、审计、回测元数据）+ 文件（行情缓存、结果） |
| 交易所接入 | CTP（仿真 / 实盘通道严格隔离）；目录 `gateway/`，目标名 `mystabx-gateway` |

**部署（v1）**：本机启动一个 C++ 后端进程，由它提供 API（生产构建下也可直接托管 Vue 静态文件）；用户用浏览器打开界面访问该 API。

**明确不做（v1）**：Swift / AppKit 原生客户端（已被取代）、Python 研究工作室、只有 Vue 而没有 C++ 引擎、多租户用户权限 / RBAC、以 Qt 作为主界面。Tauri 桌面打包只作为远期可选项。

## 仓库布局（骨架已落盘）

```
mystabx/
├── README.md
├── start.sh                 # 本机一键启动 / 停止（api → ui；gateway 可选）
├── docs/                    # 设计与架构
├── ui/                      # Vue 3 + Vite + TypeScript（最小可跑）
├── api/                     # C++ server_api（Drogon）+ Python 开发桥接
├── engine/                  # 策略/回测计算核心（C++，占位）
├── runtime/                 # 实盘/仿真运行时编排（C++，占位）
├── gateway/                 # CTP 接入（C++，占位；mystabx-gateway）
├── marketdata/              # 行情归一化与分发（C++，占位）
├── risk/                    # 盘前风控 Guardian（C++，占位）
├── catalog/                 # 合约、账户、配置目录（C++，占位）
├── schemas/                 # 共享数据结构；REST/WS 消息定义（占位）
├── third_party/             # CTP SDK（头文件可入库；二进制本地）
├── deploy/                  # 宏源等配置模板
├── brand/                   # 图标、字标、AppIcon、AccentColor
├── cmake/                   # C++ 构建辅助（占位）
└── tests/                   # 测试（占位）
```

## 本机启动

```bash
./start.sh check              # 依赖与就绪检查（不拉起进程）
./start.sh                    # api (8080) → ui (5173)；缺 node_modules 时自动 npm install；端口已被本栈占用则先 stop 再重启
./start.sh --with-gateway     # 额外尝试启动 mystabx-gateway（可执行目标落地后）
./start.sh stop               # 停止 .run/pids 跟踪的进程（及可识别的 api/ui 孤儿监听）
./start.sh help
```

默认 URL：UI `http://127.0.0.1:5173/`，API `http://127.0.0.1:8080/`，健康检查 `http://127.0.0.1:8080/api/health`，行情 WS `ws://127.0.0.1:8080/ws/md?inst=c2705`（玉米主力可改，见 `deploy/config/md.toml.example`）。API 优先已构建的 `server_api`（需本机 Drogon），否则回退到 `api/dev_server.py`（stdlib Python，同提供 `/ws/md`）。失败退出时不留下孤儿进程（或用 `./start.sh stop` 清理）。再次 `./start.sh` 时若 8080/5173 仍由本项目 api/ui 占用，会复用同一 stop 路径后重启；非 mystabx 占用则报错并跳过。

## 如何阅读文档

1. [docs/product-design.md](docs/product-design.md) — 目标、范围、模块清单、非目标；§10 侧栏信息架构（v0.6.24 按实际功能命名：首页 / 浏览〔柜台接入、行情、交易、风控、回测、搭建指南…〕/ 学习〔系统学习、社区、搭建手册〕；含 §10.0 旧→新对照与 slug）；§11 首页发现区（柜台接入 / Start here，Tab 默认搭建指南）  
2. [docs/architecture.md](docs/architecture.md) — 分层、进程/线程、API、行情与报单路径、技术取舍  
3. [docs/ctp-hongyuan.md](docs/ctp-hongyuan.md) — 宏源 CTP 对接字段与凭证约定  
4. [docs/ctp-md-ws.md](docs/ctp-md-ws.md) — 行情 WebSocket 合同、玉米主力、mock/CTP 降级  
5. [docs/assets/architecture-overview.svg](docs/assets/architecture-overview.svg) — 分层示意  
6. [docs/assets/marketdata-delivery.svg](docs/assets/marketdata-delivery.svg) — CTP 行情数据交付架构（按当前代码）  
7. [docs/assets/marketdata-flow.svg](docs/assets/marketdata-flow.svg) — CTP 行情 tick 数据流转流程（含重连 / 背压现状）  
8. [third_party/ctp/README.md](third_party/ctp/README.md) — CTP SDK 安装与 `MYSTABX_WITH_CTP`  
9. [docs/assets/sidebar-ia.svg](docs/assets/sidebar-ia.svg) — 侧栏信息架构与优先级示意  
10. [docs/assets/home-discover.svg](docs/assets/home-discover.svg) — 首页发现区（Brokers & platforms / Start here）开发规格示意  

## 版本记录

| 版本 | 日期 | 说明 |
| --- | --- | --- |
| v0.5.0 | 2026-12-08 | 重建文档基线；当时默认 Swift 原生同进程客户端 |
| v0.6.0 | 2026-12-08 | 前端切换为 Vue 3 + 浏览器，对接 C++ HTTP/WebSocket API；移除 ObjC++ 桥与 Swift 客户端规划 |
| v0.6.1 | 2026-12-08 | 按架构文档落盘目录骨架与约定占位 |
| v0.6.2 | 2026-12-08 | 宏源 CTP 依赖布局与对接文档/模板；恢复 brand AppIcon 与 AccentColor |
| v0.6.3 | 2026-12-08 | 根目录 `start.sh`：检查依赖、按 api→ui 启动、可选 gateway、stop/help |
| v0.6.4 | 2026-12-08 | 最小可跑本地栈：Python `/api/health` 桥接 + Vue Vite UI；`start.sh` 自动 npm install / API 回退 |
| v0.6.5 | 2026-12-08 | 首页玉米主力 CTP 行情 SSE 卡片；`/api/md/sse` + mock/CTP Md 桥；`mystabx-md-feed` |
| v0.6.6 | 2026-12-08 | C++ `server_api`（Drogon）REST+WS；首页改 `/ws/md`；CTP 仅 md-feed 管道，不进 server_api |
| v0.6.7 | 2026-12-08 | `start.sh`：端口已被本栈占用时先 `stop`（`.run/pids` + 可识别监听）再重启，不误杀无关进程 |
| v0.6.8 | 2026-12-08 | 新增 CTP 行情 WebSocket 数据交付架构图与 tick 流转流程图（按当前代码），写入 `docs/architecture.md` §4.1 |
| v0.6.9 | 2026-12-08 | Vue 首页克隆 quant.land / quants.md 布局；WS 玉米主力报价收为顶栏次要芯片 |
| v0.6.10 | 2026-12-08 | 首页页脚还原；顶栏环境芯片/主题切换/GitHub 浅色胶囊；MYSTABX 像素标题与 wordmark 品牌 |
| v0.6.11 | 2026-12-08 | `docs/product-design.md` 新增 §10 侧栏信息架构与功能规划：按参考侧栏 Home / BROWSE（MCP servers、Skills、Agents、Commands、Hooks、Settings、Plugins、Libraries、Brokers、Collections）/ RESOURCES（Learn、Community、The Playbook）定义 mystabx 功能与优先级；新增 `docs/assets/sidebar-ia.svg` |
| v0.6.12 | 2026-12-08 | 产品重新定位为「面向所有人的期货量化系统搭建知识平台」，本仓库为平台下的开源参考实现；`docs/product-design.md` §1–§8 与 §10 侧栏规划按知识目录重写（交易能力作为可搭建的内容与参考实现）；更新 `docs/assets/sidebar-ia.svg` 与 README 简介 |
| v0.6.13 | 2026-12-08 | 顶栏主题按钮对齐；页脚精简为署名+GitHub/License；侧栏底用户信息占位；环境芯片按 CTP md 显示实盘/SIM，health/WS `env` 同步 |
| v0.6.14 | 2026-12-08 | 首页 hero 改为期货量化参考栈产品定位（CTP gateway / `server_api` / Vue research UI）；统计去掉 marketplace 占位数字 |
| v0.6.15 | 2026-12-08 | Hero 换 `brand/appicon`、favicon 同源；环境芯片按 hongyuan `env_mode`/`trading_env`（宏源仿真 ⇒ 仿真，不再因 `source=ctp` 标实盘） |
| v0.6.16 | 2026-12-08 | Hero 左右分栏 + 中文专业文案；视觉改为品牌字标/字母标（替换蓝底 M）；favicon/页脚同步 |
| v0.6.17 | 2026-12-08 | Hero 文案改为知识库定位原文 + 风险声明；右侧仅保留单一字标 |
| v0.6.16 | 2026-12-08 | `docs/product-design.md` §10 深化每个侧栏菜单项的功能规划（是什么 / 列表页 / 详情页 / 与期货量化搭建的关系 / 优先级），§10.4 改为优先级与功能汇总表，新增 §10.7 侧栏底部推广位（可选，The Mystabx Playbook）、§10.8 公共页面要素；同步 `docs/assets/sidebar-ia.svg` |
| v0.6.18 | 2026-12-08 | 去掉侧栏竖分隔与顶栏双横线；hero 介绍卡再平衡字标区/特征格/免责声明；文案「中国期货」改为「国内期货市场」 |
| v0.6.19 | 2026-12-08 | favicon 改为 BX+红笔触字母标；上滑顶栏半透明毛玻璃；浅色页底极淡浅蓝柔和渐变；去掉 hero 右侧字标面板描边 |
| v0.6.20 | 2026-12-08 | 顶栏取消下滚隐藏，始终 sticky 常显；离开页顶后仍用半透明毛玻璃 |
| v0.6.21 | 2026-12-08 | `docs/product-design.md` 新增 §11 首页发现区开发规格：Brokers & platforms（文案定稿、布局、数据模型、v1 9 条柜台 / 仿真 / 交易所 / 参考实现条目，首页 8 张、空态）与 Start here（Tab 启用 / 规划中 / 隐藏、各 Tab 精选卡、徽章语义、底部 All N 规则）；实现约束、路由约定、验收标准与实现顺序；新增 `docs/assets/home-discover.svg`（仅文档） |
| v0.6.22 | 2026-12-08 | 去掉页脚与侧栏用户区上方细横线；用户 pill 上方预留升级/指南推广位 |
| v0.6.23 | 2026-12-08 | 侧栏菜单图标统一为简约 stroke SVG 套件（`SideNavIcon.vue`） |
| v0.6.24 | 2026-12-08 | `docs/product-design.md` 侧栏按 mystabx 实际功能重命名（中文显示 + 英文 slug）；新增行情/交易/风控/回测一级项；Skills→搭建指南、MCP→接口约定等；§10.0 旧→新对照；§11 Start here Tab 同步；更新 `sidebar-ia.svg` / `home-discover.svg`（仅文档，未改 `ui/`） |
| v0.6.25 | 2026-12-08 | `ui/` 侧栏按 §10.1 落地；Upgrade & guide 打开会员升级弹层（档位/周期/签到积分/结算兑折扣·券 stub）；`docs/product-design.md` §10.6–§10.9 |

## 重建说明

工作区对齐 v0.6.x 目标布局：旧 Swift / Xcode / 进程内桥代码已移除；实现按 `docs/architecture.md` 中的目录与模块边界推进，不恢复旧的 Python 研究栈与权限体系。
