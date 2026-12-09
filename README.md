# mystabx

**面向所有人的期货量化系统搭建知识平台**，聚焦国内期货市场（CTP）：任何人都可以在这里浏览、学习并动手搭建期货量化交易系统。本仓库是平台下的**开源参考实现**（Vue 3 浏览器界面 + C++ `server_api`（Drogon，REST / WebSocket）+ CTP `mystabx-md-feed`），交易能力作为可搭建的内容与参考示例，而不是只给本人使用的交易软件。

**当前状态（v0.6.59，2026-12-09，Asia/Shanghai）**：重建阶段已落盘目录骨架、宏源 CTP SDK/配置模板与品牌资源；根目录 `start.sh` 可拉起本机最小栈。优先 C++ Drogon **`server_api`**（REST + **`/ws/md`** + **`/api/docs`**，不链接 Thost）；无二进制时回退 Python 桥。知识平台（门户）侧栏 Browse/Learn ↔ `docs/<slug>/`；分类页为**标题+计数 / 摘要 / 搜索排序 / 两列大卡**（多行摘要 + 收藏 stub）；计数为文件数。量化平台演示（后台）同壳、**固定侧栏**（§12：交易 / 研究 / 系统），主内容区**铺满**；门户↔后台切换**复用已开标签**；后台 **行情** `#/backend/markets` 已接 `/ws/md`（自选 / 主报价 / 盘口 / Tick）。后台其余模块（交易台 / 组合 / 资讯 / 回测 / 策略 / 分析 / 设置 / 个人资料）详细开发规格见 **product-design §12.7–§12.14**。Vue 首页发现区按 **product-design §11** + **PaidContentCard**。游客侧栏底 Upgrade + 登录/注册；登录后 UserMenu。会员 Lite/Pro/Ultra。仓库许可 **GNU AGPL-3.0**（见 [LICENSE](LICENSE)）。**版本规范**：`x.y.z`（见 [docs/versioning.md](docs/versioning.md)）；z 明细见 [docs/changelog.md](docs/changelog.md)。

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

## 架构示意

关键图摘自 [docs/architecture.md](docs/architecture.md)；完整说明与报单路径见该文。

### 分层架构

![mystabx 分层架构总览：Vue 3 浏览器界面经 REST/WebSocket 对接本机 C++ 后端](docs/assets/architecture-overview.svg)

### CTP 行情数据交付

![CTP 行情数据交付架构：宏源 CTP → mystabx-md-feed → server_api → WebSocket /ws/md → Vue](docs/assets/marketdata-delivery.svg)

### CTP tick 流转

![CTP 行情 tick 数据流转：回调 → 管道 → TickBus → WS → 前端；含重连与背压说明](docs/assets/marketdata-flow.svg)

产品侧栏 / 首页发现区示意见 [sidebar-ia.svg](docs/assets/sidebar-ia.svg)、[home-discover.svg](docs/assets/home-discover.svg)。

## 界面预览

后台量化演示壳（侧栏含工作台 / 行情 / 自选入口）与行情页示意（**深色模式**；本机仿真连接时截取）：

| 工作台壳层（深色） | 行情三区（深色） | 主连合约列表（深色） |
| --- | --- | --- |
| ![后台壳层：侧栏工作台与行情（深色模式）](docs/assets/screenshots/ui-backend-shell.png) | ![行情页：自选/主报价/盘口与 Tick（深色模式）](docs/assets/screenshots/ui-backend-markets.png) | ![主连合约列表与主报价区（深色模式）](docs/assets/screenshots/ui-markets-main-contracts.png) |

更多截图目录：[docs/assets/screenshots/](docs/assets/screenshots/)。

## 如何阅读文档

1. [docs/README.md](docs/README.md) — 侧栏 slug ↔ `docs/<subdir>/` 归集约定与 `/api/docs`  
2. [docs/product-design.md](docs/product-design.md) — 目标、范围、模块清单、非目标；§10 侧栏 IA；§11 首页发现区  
3. [docs/architecture.md](docs/architecture.md) — 分层、进程/线程、API、行情与报单路径、技术取舍（文内已嵌架构图 / 行情流程图）  
4. [docs/versioning.md](docs/versioning.md) — **x.y.z** 版本规则（何时升 z、主文档 vs changelog 分工）  
5. [docs/changelog.md](docs/changelog.md) — 每一次 **z** 的功能与变更明细  
6. [docs/brokers/ctp-hongyuan.md](docs/brokers/ctp-hongyuan.md) — 宏源 CTP 对接字段与凭证约定  
7. [docs/marketdata/ctp-md-ws.md](docs/marketdata/ctp-md-ws.md) — 行情 WebSocket 合同、玉米主力、mock/CTP 降级  
8. [third_party/ctp/README.md](third_party/ctp/README.md) — CTP SDK 安装与 `MYSTABX_WITH_CTP`  
9. [docs/assets/](docs/assets/) — 架构 / 行情 / 侧栏 / 首页 SVG；[screenshots/](docs/assets/screenshots/) 界面截图  

## 版本记录

主文档只记 **x / y** 升级总结（`y` 升位时汇总该 `y` 下各 `z`；`x` 升位时汇总各 `y`）。每次 `z` 的明细见 [docs/changelog.md](docs/changelog.md)；规则见 [docs/versioning.md](docs/versioning.md)。

| 版本 | 日期 | 说明 |
| --- | --- | --- |
| v0.5 | 2026-12-08 | 重建文档基线；默认 Swift 原生同进程客户端（已被 v0.6 取代） |
| v0.6 | 2026-12-08 | Vue 3 + C++ API 重建线：目录骨架与宏源 CTP、`start.sh` 本机栈、`server_api`/WS 行情、知识平台定位与侧栏 IA、会员 Lite/Pro/Ultra 与游客登录、首页发现区与 PaidContentCard；并自 **v0.6.29** 起建立 x.y.z 版本规范与 z 级 changelog（功能基线种子 **v0.6.28**） |

## 许可证

本仓库（开源参考实现）采用 **GNU Affero General Public License v3.0（AGPL-3.0）**。完整条文见根目录 [LICENSE](LICENSE)。Copyright © 2026 小葫芦金。

第三方依赖（如 `third_party/` 下的 CTP SDK）仍遵循各自厂商许可证，不受本仓库 AGPL 覆盖范围改变其条款。

## 重建说明

工作区对齐 v0.6.x 目标布局：旧 Swift / Xcode / 进程内桥代码已移除；实现按 `docs/architecture.md` 中的目录与模块边界推进，不恢复旧的 Python 研究栈与权限体系。
