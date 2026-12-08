# 产品设计

| 项 | 值 |
| --- | --- |
| 版本 | v0.6.51 |
| 日期 | 2026-12-08（Asia/Shanghai） |
| 状态 | **v0.6.51**：会员连续包月 / 包月 / 年费标价重排；明细见 [changelog.md](changelog.md) |
| 许可证 | **GNU AGPL-3.0**（根目录 [LICENSE](../LICENSE)）；第三方 CTP 等仍随厂商要求 |

## 1. 一句话定位

mystabx 是**面向所有人的期货量化系统搭建知识平台**：任何人都可以在这里浏览、学习并动手搭建国内期货市场（CTP）量化交易系统，内容覆盖架构、柜台接入、行情与交易、风控与回测、搭建指南、命令与代码示例等可复用的构建块。mystabx 仓库本身是平台下的**开源参考实现**（Vue 3 浏览器界面 + C++ `server_api`（Drogon，REST / WebSocket）+ CTP `mystabx-md-feed`），用来示范「一个期货量化系统怎么搭」，而不是只给本人使用的交易软件。

## 2. 目标用户

| 用户 | 需求 | 访问方式 |
| --- | --- | --- |
| 学习者 / 入门者 | 了解期货量化系统由哪些部分组成，从哪里开始 | 公开阅读，无需账号 |
| 开发者 / 量化研究者 | 查找柜台接入、搭建指南、代码示例与接口约定，照着参考实现搭建自己的系统 | 公开阅读 + 克隆开源仓库 |
| 贡献者 | 补充文档、指南、柜台对接说明、示例项目 | 通过开源仓库（Git）提交，不引入平台内权限体系 |

## 3. 产品目标

1. **知识可浏览**：按侧栏目录（首页 / 浏览 Browse / 学习 Learn）组织内容，每类资源有说明、适用场景与接入 / 使用指南。  
2. **构建块可复用**：搭建指南、代码示例、命令、配置等以教程化、模板化的方式提供，人人可学、可复制、可改造。  
3. **有可运行的参考实现**：Vue 3 + C++ API + CTP 的开源实现与架构文档作为「标准答案」之一，读者可以本地跑起来并对照学习。  
4. **柜台接入讲清楚**：SimNow、宏源仿真、实盘 CTP 的前置、凭证、环境隔离与差异，作为核心知识内容。  
5. **从零到仿真再到实盘的路径**：通过系统学习、专题与搭建手册给出系统化的学习与搭建路线。

## 4. 范围（In Scope，v1）

**知识平台（产品主体）**

| 模块 | 能力摘要 |
| --- | --- |
| 首页 `home` | 精选内容、入门路径、最近更新、热门资源（柜台接入 / 搭建指南 / 代码示例等） |
| 浏览 Browse | 柜台接入、行情、交易、风控、回测、搭建指南、代码示例、命令、配置、接口约定、专题的目录页与详情页（见 §10） |
| 学习 Learn | 系统学习、社区（后期）、搭建手册（从零 → 仿真 → 实盘前检查） |
| 搜索 | 跨目录搜索资源（当前首页已有搜索框样式，快捷键 ⌘K） |

**开源参考实现（平台下的一个内容与示例）**

本仓库参考实现以 **GNU AGPL-3.0** 发布（见根目录 `LICENSE`）。网络提供修改版服务时须按 AGPL 提供对应完整源码；`third_party/` 等厂商 SDK 仍按其自有许可。

| 模块 | 能力摘要 |
| --- | --- |
| 行情 | CTP 行情订阅、归一化；经 `mystabx-md-feed` → `server_api` → WebSocket `/ws/md` 推送到 Vue |
| 交易 | 报单、撤单、持仓、成交、资金；仿真 / 实盘通道隔离 |
| 风控 | 盘前检查（资金、限价偏离、手数、自成交风险、交易时段等 Guardian 风格规则），在 C++ 后端执行 |
| 回测 | C++ 引擎：历史数据、撮合假设、绩效指标 |
| 配置 / 环境 | 仿真与实盘 profile、前置地址、端口与凭证约定（非 RBAC） |
| 接口 | REST / WebSocket 与 `schemas/` 消息约定 |

## 5. 非目标（Out of Scope，v1）

- 把产品定位成「仅本人使用的交易终端 / 交易软件」（交易能力作为**可搭建的内容与参考实现**存在）  
- Swift / SwiftUI / AppKit 原生客户端（v0.5.0 方案，已被取代）  
- Tauri / Electron 桌面打包（Tauri 可作为远期可选项）  
- Python 研究工作室、Jupyter、Python API 层作为一等公民  
- 平台内的完整用户、角色、权限、RBAC 体系：知识站点默认**公开只读**；内容发布通过开源仓库维护，后期如需评论 / 收藏再考虑轻量账号  
- 以 Qt 作为主界面  
- 完整机构 OMS / 合规审批流  
- 加密货币、股票多市场一等支持（架构可扩展，产品不承诺 v1）  
- 代替期货公司提供开户、托管交易或投资建议  
- 通用 MCP 服务市场、Agents / Hooks / Plugins 目录（参考站命名已废弃；不作为现行侧栏一级项）

## 6. 模块清单（产品视角）

侧栏显示以**中文为主**；括号内为路由 key（英文 slug，供 path / 数据 id）。

```
知识平台（Vue 3，浏览器，公开只读）
├── 首页 (home)                 精选、入门路径、最近更新、热门资源
├── 浏览 Browse (browse)        ← 分组标题可中英文并列
│   ├── 柜台接入 (brokers)      SimNow / 宏源 / 期货公司 CTP
│   ├── 行情 (marketdata)       marketdata + mystabx-md-feed + /ws/md
│   ├── 交易 (trading)          报撤单、持仓、成交、资金（runtime + gateway Td）
│   ├── 风控 (risk)             risk/ 盘前规则
│   ├── 回测 (backtest)         engine/ 回测与绩效
│   ├── 搭建指南 (guides)       步骤教程：接行情、下单、回测、风控
│   ├── 代码示例 (examples)     示例项目、指标 / 因子片段、模板
│   ├── 命令 (commands)         start.sh、构建、健康检查、订阅示例
│   ├── 配置 (config)           仿真 / 实盘 profile、前置、端口（非 RBAC）
│   ├── 接口约定 (api)          本站 REST / WS / schemas（不是通用 MCP 市场）
│   └── 专题 (topics)           入门、仿真→实盘、策略专题
└── 学习 Learn (learn-group)
    ├── 系统学习 (learn)
    ├── 社区 (community)        后期
    └── 搭建手册 (playbook)     从零→仿真→实盘前检查

开源参考实现（本仓库）
├── ui           Vue 3 + Vite + TypeScript（浏览器）
│        ⇅  REST（查询 / 命令）+ WebSocket（实时推送）
├── api          C++ HTTP / WebSocket 服务层（Drogon，server_api）
├── gateway      CTP 会话与回调
├── marketdata   Tick 归一化与分发（mystabx-md-feed 管道）
├── runtime      仿真 / 实盘编排与会话生命周期
├── risk         盘前风控
├── engine       回测 / 计算
├── catalog      合约与配置
└── schemas      共享结构与 API 消息定义
```

旧参考站菜单名 → 新名对照见 §10.0。

## 7. 关键体验约束

**知识平台**

- **公开可读**：目录与内容默认可被任何人浏览，不要求登录。  
- **内容可追溯**：每条资源标注来源（本仓库文档、参考实现代码、外部项目）与更新时间。  
- **风险提示**：涉及实盘、自动化下单的内容需附风险提示；平台不构成投资建议。  
- **红涨绿跌**：默认国内期货配色；品牌资源在 `brand/`。  
- **命名一致**：侧栏、面包屑、首页 Tab、路由 slug 使用同一套中文显示名 + 英文 key（§10.1）。

**开源参考实现**

- **CTP 异步**：登录、结算确认、报单回报均异步；界面只反映后端状态机，通过 WebSocket 推送更新，不自行推断登录时序。  
- **连接状态**：浏览器与后端之间断线时，界面必须明确提示并自动重连；重连后先拉一次全量快照，再接增量推送。  
- **仿真 ≠ 实盘**：仿真与实盘的前置、凭证、配置隔离，界面常驻环境标识；行情延迟可区分。  
- **失败可见**：风控拒单、柜台拒单、后端断线重连必须有明确提示与日志。  
- **运行边界**：单操作者本机运行，默认只监听回环地址；这里的「单操作者 / 无 RBAC」指参考实现的运行时，不代表知识平台只服务一个人。

## 8. 成功标准（重建阶段）

- 文档定位清晰：产品叙事以「面向所有人的期货量化系统搭建知识平台」为主；参考实现、文档与目录式资源挂在平台之下。  
- 侧栏信息架构（§10）完整，菜单名对准 mystabx 实际功能（柜台 / 行情 / 交易 / 风控 / 回测 / 指南…），每个目录项有含义、内容与优先级；开发可按英文 slug 建路由。  
- 参考实现可按架构文档独立推进：C++ 后端 HTTP/WS 最小服务 + Vue 页面连通，再 CTP 仿真行情，再下单 / 风控，再回测；这些成果作为平台上的教程与示例内容。

## 9. 相关文档

- [architecture.md](architecture.md) — 技术分层、API、进程与线程模型  
- [../README.md](../README.md) — 仓库入口与布局  
- [assets/sidebar-ia.svg](assets/sidebar-ia.svg) — 侧栏信息架构与功能规划示意（§10，v0.6.24 新命名）  
- [assets/home-discover.svg](assets/home-discover.svg) — 首页发现区（柜台接入 / Start here）开发规格示意（§11）

## 10. 侧栏信息架构与功能规划

> 来源：用户提供的侧栏截图（产品设计 §6 模块树红框）与参考站布局。**v0.6.24**：侧栏菜单名称与命名按 **mystabx 项目实际功能**重规划，显示以中文为主，路由 key 用英文 slug；**不再**把 MCP servers / Skills / Agents / Hooks / Plugins / Libraries / Settings / Collections / The Playbook 作为现行一级菜单名（旧名仅出现在 §10.0 对照表）。  
> 原则：mystabx 是**面向所有人的期货量化系统搭建知识平台**；侧栏对准本仓库模块（`gateway/`、`marketdata/`、`runtime/`、`risk/`、`engine/`、`api/`、`schemas/`、`docs/` 等）与搭建知识，而不是参考站通用 agent 市场。  
> 保留结构：每个菜单项仍按「是什么 / 列表页 / 详情页 / 与期货量化搭建的关系 / 优先级」说明（自 v0.6.16）；§10.7 侧栏底部推广位、§10.8 公共页面要素继续有效。

### 10.0 旧名 → 新名对照（迁移表）

开发改路由 / 数据 id / 图标 key 时按此表迁移，避免迷路。

| 旧侧栏名（参考站 / v0.6.11–v0.6.23） | 新显示名 | 路由 key（slug） | 说明 |
| --- | --- | --- | --- |
| Home | 首页 | `home` | 含义不变 |
| BROWSE（分组） | 浏览 Browse | `browse` | 分组标题可中英文并列 |
| Brokers | 柜台接入 | `brokers` | 含义收窄为期货 CTP 柜台 / 仿真 |
| （无独立一级） | 行情 | `marketdata` | **新增**；对应 `marketdata/` + md-feed + `/ws/md` |
| （无独立一级） | 交易 | `trading` | **新增**；报撤单 / 持仓 / 成交 / 资金 |
| （无独立一级） | 风控 | `risk` | **新增**；`risk/` 盘前规则 |
| （无独立一级） | 回测 | `backtest` | **新增**；`engine/` |
| Skills | 搭建指南 | `guides` | 步骤教程；**不是**通用 Skill 市场 |
| Libraries | 代码示例 | `examples` | 示例项目、指标 / 因子片段、模板 |
| Commands | 命令 | `commands` | 含义不变，文案中文化 |
| Settings | 配置 | `config` | 仿真 / 实盘 profile 等；**非 RBAC** |
| MCP servers | 接口约定 | `api` | **收窄**为本站 REST / WS / `schemas/`；不是通用 MCP 市场 |
| Collections | 专题 | `topics` | 含义不变 |
| RESOURCES（分组） | 学习 Learn | `learn-group` | 分组标题可中英文并列 |
| Learn | 系统学习 | `learn` | 含义不变 |
| Community | 社区 | `community` | 后期 |
| The Playbook | 搭建手册 | `playbook` | 推广文案可并用「The Mystabx Playbook」 |
| Agents | — | — | **移除**侧栏一级项 |
| Hooks | — | — | **移除**侧栏一级项 |
| Plugins | — | — | **移除**侧栏一级项 |

### 10.1 侧栏菜单树

```
首页 (home) — 精选、入门路径、最近更新、热门资源

浏览 Browse (browse)
├── 柜台接入 (brokers)        计数
├── 行情 (marketdata)         计数
├── 交易 (trading)            计数
├── 风控 (risk)               计数
├── 回测 (backtest)           计数
├── 搭建指南 (guides)         计数
├── 代码示例 (examples)       计数
├── 命令 (commands)           计数
├── 配置 (config)             计数
├── 接口约定 (api)            计数
└── 专题 (topics)             计数

学习 Learn (learn-group)
├── 系统学习 (learn)
├── 社区 (community)          后期
└── 搭建手册 (playbook)       徽章 Ebook
──────────────
底部推广卡（可选） 搭建手册 / The Mystabx Playbook → #/playbook
底部              用户信息占位（公开站点，不代表账号 / 权限）
```

- 计数：v0.6.25 起 `ui/src/App.vue` 已按新 IA 显示壳计数（柜台接入 8 等）；目录真实条目落地后改为同源计数，无条目时可显示 0 或不显示。  
- 路由约定：列表 `#/{slug}`，详情 `#/{slug}/:id`（见 §11.4.2）。  
- 配套示意：[assets/sidebar-ia.svg](assets/sidebar-ia.svg)

### 10.2 优先级口径

| 标记 | 含义 |
| --- | --- |
| **v1 必做** | 知识平台 v1 必须有可浏览的内容页（列表 + 详情），读者能从中学到并照做 |
| **v1 可先做壳** | v1 侧栏出现该项并可进入，页面为占位、少量静态条目或「即将上线」 |
| **后期** | v1 不做；侧栏可显示（置灰或标「规划中」），不承诺时间 |

- **v1 优先**：首页、柜台接入、行情、搭建指南、搭建手册、系统学习  
- **其次（可先做壳）**：交易、风控、回测、命令、配置、代码示例、接口约定、专题  
- **后期**：社区  

### 10.3 逐项功能规划

每个菜单项按统一结构说明：

| 维度 | 说明 |
| --- | --- |
| 是什么 | 一句话定义 |
| 列表页 | 读者进入该菜单首先看到的页面：筛选、标签、排序、计数 |
| 详情页 | 单个条目的正文结构、示例、下载 / 克隆、关联条目 |
| 与期货量化搭建的关系 | 对「搭一套期货量化系统」具体有什么用（举例） |
| 优先级 | v1 必做 / v1 可先做壳 / 后期 |

#### 首页 (home) — 平台首页

- **优先级**：**v1 必做**
- **是什么**：知识平台的落地页，帮助任何人快速知道「这里有什么、从哪开始」。
- **列表页（首页区块）**：
  - Hero：一句话定位 + 全局搜索（⌘K）+ 「从这里开始」「查看参考实现」入口。
  - 入门路径：认识系统 → 本地跑起参考实现 → 接通仿真行情 → 仿真交易闭环 → 回测与实盘前检查；链接到系统学习 / 搭建手册 / 搭建指南。
  - 精选内容：如宏源仿真对接、接 CTP 行情指南、架构文章。
  - 目录入口：§11「柜台接入」卡区 +「Start here」按浏览目录的精选 Tab。
  - 热门资源：柜台接入 / 搭建指南 / 代码示例等卡片。
  - 最近更新：按日期排序的资源与文档。
  - 参考实现入口：开源仓库与 `./start.sh` 说明。
- **详情页**：无；区块链接到各目录列表 / 详情。
- **与期货量化搭建的关系**：让新手 30 秒内知道从哪里开始，让开发者直接找到 CTP 对接、指南与代码。
- **v1 内容清单**：定位文案、一条入门路径、精选 3 条、目录入口、最近更新。

#### 浏览 Browse

##### 柜台接入 (brokers)

- **优先级**：**v1 必做**
- **是什么**：SimNow、宏源仿真 / 实盘、各期货公司 CTP、以及本仓库参考实现的**柜台与环境接入知识**（前置、凭证、差异、排错）。
- **列表页**：卡片（名称、环境标签仿真 / 实盘、平台、关联资源数）；筛选：仿真 / 实盘 / 交易所 / 参考实现；对比入口（仿真 vs 实盘字段差异）。
- **详情页**：连接信息（Md/Td 前置、BrokerID、AppID 约定）、接入步骤、与参考实现配置文件对应关系、差异说明、排错、关联搭建指南 / 命令 / 配置。
- **与期货量化搭建的关系**：没有正确的柜台接入就跑不通行情与交易；是搭建路径的第一块硬知识。
- **仓库对应**：`docs/brokers/ctp-hongyuan.md`、`gateway/`、`third_party/ctp/`、宏源 / SimNow 配置模板。

##### 行情 (marketdata)

- **优先级**：**v1 必做**
- **是什么**：CTP 行情从柜台到浏览器的**数据通路知识与参考实现说明**（订阅、归一化、推送、mock / CTP 降级）。
- **列表页**：按主题（管道总览、合约订阅、WebSocket 合同、mock 降级、交易所品种笔记）列出条目。
- **详情页**：架构图、tick 流转、字段说明、示例订阅、关联命令与接口约定。
- **与期货量化搭建的关系**：行情是一切研究与交易的输入；读者可对照 `mystabx-md-feed` → `server_api` → `/ws/md` 搭自己的通路。
- **仓库对应**：`marketdata/`、`docs/marketdata/ctp-md-ws.md`、`docs/marketdata/ctp-md-sse.md`、相关 SVG。

##### 交易 (trading)

- **优先级**：**v1 可先做壳**
- **是什么**：报单、撤单、委托、成交、持仓、资金等**交易闭环**的知识与参考实现边界（仿真优先）。
- **列表页**：主题卡（报撤单流程、持仓与资金、仿真闭环检查清单）；标签：仿真优先 / 涉及实盘。
- **详情页**：状态机说明、与 gateway Td / `runtime/` 的关系、风险提示、关联风控与搭建指南。
- **与期货量化搭建的关系**：把「能看行情」推进到「能在仿真里完成一笔闭环」。
- **仓库对应**：`runtime/`、`gateway/`（Td）、未来交易 API。

##### 风控 (risk)

- **优先级**：**v1 可先做壳**
- **是什么**：盘前风控规则与检查清单（Guardian 风格：资金、限价带、手数、交易时段、重复单等）。
- **列表页**：规则条目 + 适用环境；筛选：资金 / 价格 / 手数 / 时段。
- **详情页**：规则定义、伪代码或 C++ 对应位置、拒单提示约定、关联交易与搭建指南。
- **与期货量化搭建的关系**：实盘前必须有一层可解释的盘前检查；教程默认仿真。
- **仓库对应**：`risk/`。

##### 回测 (backtest)

- **优先级**：**v1 可先做壳**
- **是什么**：历史数据、撮合假设、绩效指标与回测流程说明（对照 `engine/`）。
- **列表页**：流程卡（数据准备、撮合假设、绩效解读、示例策略回测）；标注目录骨架 / 已实现。
- **详情页**：步骤、输入输出、指标含义、关联代码示例与搭建指南。
- **与期货量化搭建的关系**：在仿真交易之外提供可复现的研究闭环。
- **仓库对应**：`engine/`、`data/`（若有）。

##### 搭建指南 (guides) ← 原 Skills

- **优先级**：**v1 必做**
- **是什么**：面向「搭建期货量化系统」某一环节的**步骤化教程**（接行情、本地启动、WebSocket 接入、下单闭环、风控检查、回测步骤等）。
- **列表页**：难度、标签（行情 / 交易 / 风控 / 回测 / 环境）、推荐顺序、预计时长。
- **详情页**：目标、前置条件、分步操作、示例、验证方式、排错、可复制片段、关联柜台 / 命令 / 代码示例。
- **与期货量化搭建的关系**：把分散模块串成「照着做就能跑」的路径。
- **边界**：不是通用 AI Skill 市场；条目必须能落到本仓库或国内期货 CTP 语境。

##### 代码示例 (examples) ← 原 Libraries

- **优先级**：**v1 可先做壳**
- **是什么**：可浏览、克隆、改造的示例项目、指标 / 因子片段、模板仓库与模块导读。
- **列表页**：类型（模块导读 / 片段 / 模板）、语言（C++ / TS / 配置）、许可证。
- **详情页**：目录结构、快速开始、关键代码讲解、克隆地址、关联搭建指南。
- **与期货量化搭建的关系**：减少从零写胶水代码；优先讲本仓库 `ui/`、`api/`、`marketdata/` 等。
- **仓库对应**：各模块 README、`catalog/`、示例片段。

##### 命令 (commands)

- **优先级**：**v1 可先做壳**
- **是什么**：本机搭建与运维常用命令模板（可复制）：`./start.sh`、构建、健康检查、订阅合约、看日志。
- **列表页**：分组（启动 / 停止、构建、健康、行情、排错）；一键复制。
- **详情页**：参数说明、预期输出、常见错误、关联配置。
- **与期货量化搭建的关系**：降低「环境没起来」的摩擦。
- **仓库对应**：根目录 `start.sh`、`cmake/`、健康检查 API。

##### 配置 (config) ← 原 Settings

- **优先级**：**v1 可先做壳**
- **是什么**：本地搭建与运行时的**配置指南**（仿真 / 实盘 profile、前置地址、端口、凭证存放约定）。**不是**完整权限 / RBAC 设置中心。
- **列表页**：配置主题、涉及文件、适用环境。
- **详情页**：配置项表、模板（可复制）、仿真↔实盘切换步骤、安全提示（凭证不进仓库）。
- **与期货量化搭建的关系**：错误配置是对接失败的首因；与柜台接入详情交叉引用。

##### 接口约定 (api) ← 原 MCP servers（收窄）

- **优先级**：**v1 可先做壳**（内容可先做壳；首页 Tab 可标「规划中」）
- **是什么**：**本站** REST / WebSocket / `schemas/` 的接口与消息约定目录（健康检查、行情信封、后续交易命令等）。**不是**通用 MCP 服务市场，也不承诺提供自建 MCP 服务。
- **列表页**：按协议（REST / WS）与资源（health、md、orders…）列出；标注稳定 / 草案。
- **详情页**：路径、方法、请求 / 响应 JSON 示例、错误码、版本、关联 schemas 文件。
- **与期货量化搭建的关系**：别人要对接或复刻参考实现时，先看清合同再写客户端。
- **仓库对应**：`api/`、`schemas/`、`docs/marketdata/ctp-md-ws.md`。

##### 专题 (topics) ← 原 Collections

- **优先级**：**v1 可先做壳**
- **是什么**：编辑整理的有序专题合集（入门路径、仿真→实盘、某类策略、某交易所品种笔记）。
- **列表页**：主题标签、条目数、推荐受众。
- **详情页**：有序列表（链到指南 / 柜台 / 行情等详情）、关联系统学习章节。
- **与期货量化搭建的关系**：按目标打包阅读顺序，避免在目录里迷路。

#### 学习 Learn

##### 系统学习 (learn)

- **优先级**：**v1 必做**
- **是什么**：系统化学习路径——期货与 CTP 基础、参考实现架构、策略与风控概念。
- **列表页**：入门 / 进阶 / 实战路线；章节进度（可选，v1 可静态）。
- **详情页**：章节正文、图示、练习、上下章导航；链到搭建指南与行情 / 交易文档。
- **与期货量化搭建的关系**：给「不知道先看什么」的读者一条主线。

##### 社区 (community)

- **优先级**：**后期**
- **是什么**：开源仓库、Discussions、贡献指南等社区入口。
- **列表页 / 详情页**：入口卡，主要跳转外部（GitHub 等）。
- **与期货量化搭建的关系**：贡献文档与示例的通道；v1 不承诺运营社区产品。

##### 搭建手册 (playbook) ← 原 The Playbook

- **优先级**：**v1 必做**
- **是什么**：从零搭建 → 本地跑通 → 仿真行情 / 交易 → 实盘前检查的**操作手册**（可标 Ebook）。
- **列表页**：章节目录、电子书 / 下载（若有）。
- **详情页**：分章步骤、检查清单、风险提示、链到柜台接入 / 配置 / 风控。
- **与期货量化搭建的关系**：端到端手册，与「搭建指南」单点教程互补。
- **推广名**：侧栏与推广位可用 **搭建手册 / The Mystabx Playbook**。

### 10.4 优先级与功能汇总

| 分组 | 侧栏项（显示名） | slug | 一句话功能 | 列表页要点 | 详情页要点 | 优先级 |
| --- | --- | --- | --- | --- | --- | --- |
| 顶部 | 首页 | `home` | 精选、入门路径、最近更新、热门资源 | 入门路径、精选、发现区、最近更新 | 无 | **v1 必做** |
| 浏览 | 柜台接入 | `brokers` | SimNow / 宏源 / 期货公司 CTP 接入与差异 | 环境、平台、对比 | 连接信息、步骤、排错 | **v1 必做** |
| 浏览 | 行情 | `marketdata` | CTP 行情通路与 `/ws/md` 合同 | 主题卡、合约 / 管道 | 架构、字段、示例 | **v1 必做** |
| 浏览 | 交易 | `trading` | 报撤单、持仓、成交、资金 | 仿真优先主题 | 状态机、风险提示 | v1 可先做壳 |
| 浏览 | 风控 | `risk` | 盘前规则与检查清单 | 规则类型筛选 | 规则定义、拒单约定 | v1 可先做壳 |
| 浏览 | 回测 | `backtest` | 回测流程与绩效 | 流程卡 | 步骤、指标、示例 | v1 可先做壳 |
| 浏览 | 搭建指南 | `guides` | 步骤化搭建教程 | 难度、标签、推荐序 | 步骤、验证、排错 | **v1 必做** |
| 浏览 | 代码示例 | `examples` | 示例项目与代码片段 | 类型、语言 | 结构、克隆、讲解 | v1 可先做壳 |
| 浏览 | 命令 | `commands` | 可复制命令模板 | 分组、一键复制 | 参数、输出、错误 | v1 可先做壳 |
| 浏览 | 配置 | `config` | 仿真 / 实盘 profile 等（非 RBAC） | 主题、文件 | 配置表、切换步骤 | v1 可先做壳 |
| 浏览 | 接口约定 | `api` | 本站 REST / WS / schemas | 协议、稳定性 | 合同、示例 JSON | v1 可先做壳 |
| 浏览 | 专题 | `topics` | 编辑向专题合集 | 主题、条目数 | 有序列表 | v1 可先做壳 |
| 学习 | 系统学习 | `learn` | 系统化学习路径 | 入门 / 进阶 / 实战 | 章节、练习 | **v1 必做** |
| 学习 | 社区 | `community` | 社区与贡献入口 | 入口卡 | 外链 | 后期 |
| 学习 | 搭建手册 | `playbook` | 从零→仿真→实盘前检查 | 章节、Ebook | 步骤、清单、风险 | **v1 必做** |

### 10.5 参考实现能力与侧栏菜单对应

v0.6.24 起，行情 / 交易 / 风控 / 回测等**既是侧栏一级目录**，也直接映射仓库模块；下表供内容归属与开发对照。

| 参考实现能力 | 仓库路径 | 侧栏一级（slug） | 内容形式 |
| --- | --- | --- | --- |
| 行情 | `marketdata/`、md-feed、`/ws/md` | 行情 (`marketdata`)；相关指南 / 命令 / 接口约定 | 架构图、字段合同、订阅示例 |
| 交易 | `runtime/`、`gateway/` Td | 交易 (`trading`)；搭建指南、搭建手册 | 流程、仿真闭环、检查清单 |
| 风控 | `risk/` | 风控 (`risk`)；搭建指南、专题 | 规则说明、检查清单 |
| 回测 | `engine/` | 回测 (`backtest`)；代码示例、搭建指南 | 教程、示例代码 |
| 柜台 / CTP | `gateway/`、`docs/brokers/`、`docs/marketdata/`、`third_party/ctp/` | 柜台接入 (`brokers`) | 对接指南、差异表 |
| 配置 / 环境 | 配置模板、`catalog/` | 配置 (`config`)；柜台接入 | 配置模板、隔离说明 |
| HTTP / WS 合同 | `api/`、`schemas/` | 接口约定 (`api`) | 路径、JSON、版本 |
| 本地启停 | `start.sh`、`cmake/` | 命令 (`commands`) | 可复制命令 |
| 端到端手册 | `docs/` | 搭建手册 (`playbook`)、系统学习 (`learn`) | 章节、清单 |

### 10.6 与当前首页的关系

- Vue 首页（v0.6.9 克隆，经 v0.6.10–v0.6.42 迭代）：**侧栏已按 §10.1 显示**首页 / 浏览（柜台接入…专题）/ 学习（系统学习、社区规划中、搭建手册 Ebook）；图标 key 对齐新 slug（`SideNavIcon.vue`）。  
- **v0.6.42**：浏览 / 学习各项映射 `docs/<slug>/`；列表页列出该目录 `.md`，详情页渲染正文；侧栏计数 = 文件数（见 [README.md](README.md)）。  
- **v0.6.48**：分类页头（标题 + 计数 + 摘要）+ 搜索/排序行 + 卡片网格（`DocsCatalogPage`，Libraries 风格）。  
- **v0.6.49**：分类卡片加大为两列、摘要多行、底部星标收藏数（stub）。  
- **命名**：知识平台 = **门户**；量化平台演示 = **后台**（同壳层，侧栏菜单不同；顶栏入口新标签打开）。  
- **后台侧栏**见 §12（固定菜单，非 `docs/` 驱动）。  
- 首页发现区两块见 §11（`home-discover.ts` 已落地）。  
- 游客侧栏底部 **Upgrade & guide** 打开会员升级弹层（§10.9）；已登录点用户区打开。搭建手册仍在 `#/playbook`。

### 10.7 侧栏底部与推广位

| 位置 | 状态 | 说明 |
| --- | --- | --- |
| 侧栏用户区上方推广位（`PaidContentCard` compact / 旧 `.side-promo`） | v0.6.25：点击打开升级权益弹层；展示积分余额。**v0.6.30**：标题用 `--font-sans`。**v0.6.35**：仅游客展示；登录后隐藏 | 游客固定在侧栏底部；不再仅跳转 `#/playbook` |
| 侧栏底部用户信息 | v0.6.27：游客显示登录/注册；已登录显示用户 pill。**v0.6.36**：头像英文首字母 / 中文末两字。**v0.6.37**：点用户 pill 打开 `UserMenu`。**v0.6.44**：用户名旁 Lite/Pro/Ultra 徽章 | 鉴权为前端 stub（`useAuth`）；真实 OAuth / 会话后期；签到需 signedIn |

### 10.9 会员升级与积分（UI stub，v0.6.25）

参考 TRAE 权益升级交互，mystabx 先做 **UI + 本地状态**，真实支付 / 账号后接。

| 项 | 说明 |
| --- | --- |
| 入口 | **游客**：侧栏「Upgrade & guide」→ `MembershipModal`。**已登录（v0.6.37）**：用户卡 → `UserMenu` →「升级权益」→ `MembershipModal`；菜单内可每日签到 / 退出登录 |
| 档位 | **Lite**（免费）/ **Pro** / **Ultra**（无 Pro+）；权益与标价见 `ui/src/api/membership.ts` |
| 标价（v0.6.51） | **Pro**：连续包月 ¥59 / 包月 ¥69 / 年费 ¥468；**Ultra**：连续 ¥149 / 包月 ¥169 / 年费 ¥1908。关系：连续包月 < 包月；年费总价 < 包月×12（Pro 折算约 ¥39/月，Ultra 约 ¥159/月） |
| 周期 | **v0.6.36**：连续包月（默认）/ 包月 / 年费；**v0.6.51**：三档标价分立，年费角标按 Pro 相对包月×12 动态显示节省比例；**v0.6.50**：续费提示行固定高度防抖动 |
| 签到积分 | 注册 stub（首次访问写入）后每日签到 +10；余额 localStorage；推广位展示余额 |
| 结算兑换 | 积分兑折扣（100 分 = ¥1，最高标价 30%）或兑券（500 分 = ¥20，满 ¥49）；确认后扣减积分并写入本地档位；扫码支付为占位 |
| 非目标 | 真实收银、自动续费扣款、服务端积分账本（后期） |
| 登录依赖 | 每日签到需 `signedIn`；游客点签到会打开登录弹层 |
| 遮罩关闭 | **v0.6.34**：与 Auth 共用 `useBackdropDismiss`——仅当 pointerdown 与 pointerup 都落在遮罩（非对话框）时关闭；对话框内选中拖出再松开不关 |

### 10.10 游客登录 / 注册入口（UI stub，v0.6.27）

| 项 | 说明 |
| --- | --- |
| 顶栏右侧 | **v0.6.31**：游客不再显示登录/注册（保留 GitHub 胶囊）。**v0.6.38**：主题旁「量化平台演示」。**v0.6.42**：知识平台=门户、量化平台演示=后台；已登录在**新标签**打开后台（同壳层、侧栏菜单不同）；游客 → Auth。**v0.6.40**：去掉顶栏用户芯片，用户入口仅侧栏。**v0.6.46**：后台顶栏按钮文案「返回门户」。**v0.6.47**：后台侧栏固定 IA 见 §12 |
| 侧栏底部 | 游客：Upgrade 卡 + 登录引导 + 登录/注册（**游客鉴权主入口**）。**v0.6.35**：登录后隐藏 Upgrade 卡与登录区；仅用户 pill。**v0.6.37**：点 pill 打开 `UserMenu` |
| 用户菜单 | **v0.6.37**：`UserMenu` 弹出层——头像/姓名/档位/积分；升级权益 CTA；每日签到；邀请 stub；列表（我的账户/消息/语言/主题/设置…）；底部退出登录。**v0.6.39**：右上角关闭（X）。**v0.6.40**：主题子菜单暗色/亮色/跟随系统（勾选）。**v0.6.44/46**：用户名右上角档位角标。**v0.6.45**：签到为抬头右侧文字按钮；徽章 Lite 灰 / Pro 蓝 / Ultra 金；Ultra 隐藏升级权益 |
| 弹层 | 登录 / 注册 Tab；注册与忘记密码：邮箱 + 验证码 + 密码（`api/authMail.ts` stub）；第三方：微信、飞书、GitHub（官方 SVG，固定 20×20 方框 + `object-fit: contain`）；底部为柔和免责说明（无刺眼 monospace 路径） |
| 本地测试账号 | **v0.6.35**：仅 `npm run dev`；从 `.env.development.local` 读 `VITE_LOCAL_TEST_EMAIL` / `VITE_LOCAL_TEST_PASSWORD` 预填登录框；`import.meta.env.DEV` 守卫，生产构建不嵌入。模板见 `ui/.env.development.example` |
| 遮罩关闭 | **v0.6.34**：`useBackdropDismiss`；选中弹层内文字后拖出松开不关闭；点遮罩按下并松开才关 |
| 状态 | `composables/useAuth`：`guest \| signedIn`，localStorage 持久化 |
| 防误拖 | 侧栏/顶栏 `user-select` / `-webkit-user-drag: none` + `dragstart` preventDefault |
| 环境芯片 | 首页顶栏已移除；可复用 `components/debug/EnvStatusChip.vue`（debug/admin） |

### 10.8 公共页面要素（跨菜单）

- **面包屑**：首页 › 分组（浏览 / 学习）› 目录中文名 › 条目标题。  
- **目录通用元信息**：标题、一句话简介、标签、难度 / 适用环境（仿真 / 实盘）、来源、更新日期、许可证（代码类）。  
- **操作**：复制代码 / 命令、克隆仓库、下载（模板、电子书）。  
- **关联条目**：详情页底部按新目录名列出相关搭建指南 / 柜台接入 / 代码示例等，形成「学习 → 动手 → 对接」跳转链。  
- **风险提示**：涉及实盘、自动化下单的页面固定显示「仅供学习，不构成投资建议；实盘前请先在仿真环境验证」。  
- **搜索**：全局搜索（⌘K）跨目录检索，结果标注所属目录中文名。  
- **来源可追溯**：每条内容标注来自本仓库文档、参考实现代码或外部项目。  
- **命名**：UI 显示中文名；`id` / path / 数据文件字段用 §10.1 英文 slug。

## 11. 首页发现区开发规格（柜台接入 / Start here）

> 来源：用户提供的首页截图，红框标出 hero 下方两块。布局可沿用现有 `.grid-4` / Tab 样式；**内容与命名按 v0.6.24 新 IA**。上块对应侧栏 **柜台接入 (`brokers`)**；下块 Start here 的 Tab 对应浏览目录的新中文名 + slug。  
> **v0.6.28**：`ui/src/data/home-discover.ts` + `HomePage.vue` 已按本节落地。配套示意：[assets/home-discover.svg](assets/home-discover.svg)。侧栏定义见 [§10](#10-侧栏信息架构与功能规划)。

### 11.1 范围与现状

| 项 | 现状（v0.6.28） | 本节目标 |
| --- | --- | --- |
| 上块 | 8 张期货柜台 / 仿真 / 交易所 / 参考实现卡 | 已落地；链到 `#/brokers/...` |
| 下块 Start here | Tab：搭建指南（默认）/ 柜台接入 / 命令 / 配置 / 代码示例 / 接口约定（规划中） | 已落地；数据见 `home-discover.ts` |
| 付费介绍卡 | `PaidContentCard` 全宽 + 侧栏/rail 紧凑变体 | 搭建手册 / 会员权益；主 CTA 打开升级弹层；英文标题 `--font-sans`（Inter），中文 UI `--font-ui`（Hanken）（v0.6.30） |
| 路由 | vue-router hash | `#/{slug}` |

页面顺序（不变）：顶栏 → Hero → **柜台接入（Brokers & platforms 布局位）** → **Start here** → 推广区（搭建手册）→ 页脚。

### 11.2 A. 柜台接入区（布局位可保留英文标题 Brokers & platforms）

#### 11.2.1 区块目的与文案定稿

- **目的**：按「柜台 / 仿真环境 / 交易所 / 参考实现」给入口；点卡进入该对象的 CTP 接入说明与关联搭建指南 / 命令 / 配置 / 代码示例。
- **标题**：
  - 推荐中文：**柜台接入**
  - 若暂保留布局英文：`Brokers & platforms`（须在副标题或侧栏使用「柜台接入」以免与旧 IA 混淆）
- **副标题定稿**：
  - 中文：**期货公司、仿真柜台与交易所的 CTP 接入知识，以及本仓库参考实现**
  - 英文（可选）：CTP access guides for futures brokers, simulation environments and exchanges, plus the mystabx reference stack
- **右上链接**：`全部柜台 →` 或 `All brokers →`，目标 `#/brokers`（侧栏「柜台接入」列表页）。

#### 11.2.2 布局

沿用现有样式，不改 CSS：

| 视口宽度 | `.grid-4` 列数 | 8 张卡的排法 |
| --- | --- | --- |
| > 1499px | 4 列 | 2 行 × 4 张 |
| 1024–1499px | 3 列 | 3 + 3 + 2 |
| 640–1023px | 2 列 | 4 行 × 2 张 |
| ≤ 639px | 1 列 | 8 行 |

- 每张卡（`.broker-card`）：左侧 40×40 字母块（`.logo-tile`），右侧名称 + 一行 meta（资源数 · 环境标签）。

#### 11.2.3 数据模型（TypeScript）

```ts
export type BrokerEnv = "sim" | "live" | "exchange" | "reference";

export interface BrokerCard {
  id: string;           // 详情 slug，如 "hongyuan-sim"
  name: string;         // 显示名
  meta: string;         // 可由 resourceCount + tags 生成
  letter: string;       // 字母块文字
  color: string;        // 字母块底色
  light?: boolean;
  env: BrokerEnv;
  tags: string[];       // 如 ["仿真", "CTP"]
  resourceCount: number; // 0 → UI 显示「内容整理中」
  href: string;         // "#/brokers/hongyuan-sim"
}
```

建议数据文件：`ui/src/data/home-discover.ts`（与 Start here 共用导出）。

#### 11.2.4 v1 条目清单

首页展示 8 张；第 9 条只在 `#/brokers` 列表页。

| # | id | 显示名 | env | 备注 |
| --- | --- | --- | --- | --- |
| 1 | `hongyuan-sim` | 宏源仿真 | sim | 优先；有 `docs/brokers/ctp-hongyuan.md` |
| 2 | `simnow` | SimNow | sim | 官方仿真 |
| 3 | `hongyuan-live` | 宏源实盘 | live | 风险提示 |
| 4 | `mystabx-ref` | mystabx 参考实现 | reference | Vue3 + C++ + CTP |
| 5 | `shfe` | 上期所 | exchange | 品种 / 时段笔记 |
| 6 | `dce` | 大商所 | exchange | 可关联玉米主力 |
| 7 | `czce` | 郑商所 | exchange | |
| 8 | `cffex` | 中金所 | exchange | |
| 9 | `other-brokers` | 其它期货公司 CTP | sim/live | **仅列表页** |

#### 11.2.5 空态与资源数为 0

- `resourceCount === 0`：meta 显示「内容整理中」+ 环境标签，卡片仍可点进详情壳页。  
- 整区不应出现参考站美股 / 加密交易所名称。

#### 11.2.6 与 §10 柜台接入目录的关系

首页 8 卡 ⊂ `#/brokers` 列表；`id` 与详情页共用。关联内容可链到搭建指南、行情、配置等，但本区主跳转仍是柜台详情。

### 11.3 B. Start here

#### 11.3.1 区块目的与文案定稿

- **目的**：按浏览目录给出「先看这些」精选卡。  
- **标题**：可保留 `Start here`，或中文 **从这里开始**。  
- **副标题定稿**：按目录精选期货量化系统搭建的入门内容：先看本仓库参考实现与官方文档，再看社区补充。

#### 11.3.2 Tab 列表与 v1 状态

| Tab 显示名 | slug（`tab` 字段） | 状态 | 说明 |
| --- | --- | --- | --- |
| 搭建指南 | `guides` | **启用**，**默认选中** | 原 Skills |
| 柜台接入 | `brokers` | 启用 | 与上块数据同源 id |
| 命令 | `commands` | 启用 | |
| 配置 | `config` | 启用 | 原 Settings |
| 代码示例 | `examples` | 启用 | 原 Libraries |
| 接口约定 | `api` | **规划中** | 原 MCP servers 收窄；可显示但空态 / 禁用切换内容 |
| 行情 / 交易 / 风控 / 回测 | 对应 slug | v1 可不进 Start here Tab（侧栏已有一级）；若加入则最多各 1–2 张精选 | 避免 Tab 过长 |
| 社区及相关 | — | **隐藏** | |
| 旧 Agents / Hooks / Plugins / MCP servers / Skills / Settings / Libraries | — | **不得再作为 Tab 名** | |

#### 11.3.3 各启用 Tab 的精选卡片

**搭建指南 (`guides`)** — 默认 Tab，建议 6 张：

| id | 名称 | 摘要 | 徽章 |
| --- | --- | --- | --- |
| `guide-ctp-md` | 接 CTP 行情 | 登录行情前置、订阅合约，经 md-feed 与 server_api 推到浏览器 | 本站 · 只读 · 推荐 |
| `guide-start-local` | 本地启动参考实现 | `./start.sh` 检查依赖，按 api → ui 拉起最小栈 | 本站 · 只读 |
| `guide-ws-md` | 行情 WebSocket 接入 | `/ws/md` 信封、断线重连、mock / CTP 来源与环境标识 | 本站 · 只读 |
| `guide-risk-checklist` | 风控检查清单 | 盘前 Guardian：限价带、手数、资金、时段与重复单 | 本站 · 只读 |
| `guide-sim-loop` | 仿真交易闭环 | 报单 → 风控 → 柜台回报 → 委托 / 成交 / 持仓核对 | 本站 · 仿真优先 |
| `guide-backtest` | 回测步骤 | 历史数据、撮合假设、绩效解读（engine 目录骨架时标注） | 本站 · 只读 |

**柜台接入 (`brokers`)** — 建议 5 张：与 §11.2.4 前几条对齐（宏源仿真、SimNow、宏源实盘、参考实现、大商所等）。

**命令 (`commands`)** — 建议 4 张：`start.sh` 启动 / 停止、`start.sh check`、构建 `server_api`、订阅玉米主力示例。

**配置 (`config`)** — 建议 4 张：宏源仿真 profile、实盘隔离注意、端口 8080/5173、凭证本地存放约定。

**代码示例 (`examples`)** — 建议 4–6 张：`ui` 行情芯片、`server_api` 健康检查、md-feed 管道、schemas 行情信封等模块导读。

**接口约定 (`api`)** — 规划中：空态文案「本站 REST / WS 合同整理中」，链到 `#/api` 壳页；勿再展示通用 MCP 市场条目。

#### 11.3.4 Tab 切换行为与底部链接规则

- 切换 Tab 只替换下方卡片，不跳页。  
- 底部链接：`全部 N 个{显示名} →`，目标 `#/{slug}`；N 为该目录已发布条目数（可与侧栏计数同源）。  
- 规划中 Tab：不展示假数字；文案如「查看接口约定（规划中）→」。

#### 11.3.5 数据模型与 `startCards` 结构

```ts
export type StartTabId =
  | "guides"
  | "brokers"
  | "commands"
  | "config"
  | "examples"
  | "api";

export interface StartTab {
  id: StartTabId;
  label: string;          // 中文显示名
  visibility: "on" | "soon" | "off";
}

export type CardSource = "site" | "official" | "community";
export type CardEnv = "read" | "paper" | "live";

export interface StartCard {
  id: string;
  tab: StartTabId;
  name: string;
  desc: string;
  source?: CardSource;
  env: CardEnv;
  recommended?: boolean;
  href: string;           // "#/guides/guide-ctp-md"
}
```

- `startCards: Record<StartTabId, StartCard[]>` 或扁平数组按 `tab` 过滤。  
- **默认**：`activeTab = "guides"`。

#### 11.3.6 徽章语义（不是权限）

| 字段 | 值 | 显示 | 含义 |
| --- | --- | --- | --- |
| `source` | `site` | 本站 | 本仓库文档 / 参考实现 |
| `source` | `official` | 官方 | 期货公司 / 上期技术等 |
| `source` | `community` | 社区 | 社区贡献 |
| `env` | `read` | 只读 | 不涉及下单 |
| `env` | `paper` | 仿真优先 | 只在仿真讲解 |
| `env` | `live` | 涉及实盘 | 详情页固定风险提示 |
| `recommended` | `true` | 推荐 | 编辑推荐 |

去掉参考站 GitHub 星标数字。徽章不代表用户权限；v1 不做 RBAC。

#### 11.3.7 与侧栏浏览目录的关系

| Start here Tab | 侧栏目录 | 关系 |
| --- | --- | --- |
| 搭建指南 | 浏览 › 搭建指南 | 精选 ⊂ 列表；→ `#/guides` |
| 柜台接入 | 浏览 › 柜台接入 | 与上块共用 `id`；→ `#/brokers` |
| 命令 | 浏览 › 命令 | → `#/commands` |
| 配置 | 浏览 › 配置 | → `#/config` |
| 代码示例 | 浏览 › 代码示例 | → `#/examples` |
| 接口约定（规划中） | 浏览 › 接口约定 | → `#/api` 壳页 |

### 11.4 C. 实现约束

#### 11.4.1 数据来源

v1 静态数据放在 `ui/src/data/home-discover.ts`（或暂留 `App.vue`）；后期可改 JSON / CMS。侧栏 `browseNav` 的 label / path / 计数应与本节 slug 一致。

#### 11.4.2 路由约定

当前无 vue-router；v1 用 hash：

| 页面 | path |
| --- | --- |
| 柜台列表 | `#/brokers` |
| 柜台详情 | `#/brokers/:id` |
| 搭建指南列表 / 详情 | `#/guides`、`#/guides/:id` |
| 行情 / 交易 / 风控 / 回测 | `#/marketdata`、`#/trading`、`#/risk`、`#/backtest`（及 `/:id`） |
| 命令 / 配置 / 代码示例 / 接口 / 专题 | `#/commands`、`#/config`、`#/examples`、`#/api`、`#/topics` |
| 系统学习 / 社区 / 搭建手册 | `#/learn`、`#/community`、`#/playbook` |

旧 path（如 `#/skills`、`#/settings`、`#/libraries`、`#/mcp-servers`）若曾写入文档或书签，实现时可做重定向到上表（可选）。

#### 11.4.3 其他约束

- 不引入 RBAC；实盘相关文案必须有风险提示。  
- 不恢复 Agents / Hooks / Plugins / 通用 MCP 市场内容。  
- 浅色 / 深色主题下字母块与徽章可读。  
- 改 `ui/` 时同步侧栏图标 key（现有 `SideNavIcon.vue` 仍按旧英文名，需另任务映射到新 slug）。

### 11.5 验收标准

**柜台接入区**

- [ ] 8 张卡均为期货 / 仿真 / 交易所 / 参考实现，无参考站美股 / 加密名称。  
- [ ] 副标题为中文定稿；右上链到 `#/brokers`。  
- [ ] `resourceCount === 0` 显示「内容整理中」。  
- [ ] 点击目标为 `#/brokers/:id`。

**Start here**

- [ ] Tab 显示名为中文新 IA；默认 **搭建指南**。  
- [ ] 无 MCP servers / Skills / Agents / Hooks / Plugins / Libraries / Settings 作为现行 Tab 名。  
- [ ] 接口约定为规划中或空态；隐藏社区类。  
- [ ] 徽章为中文「本站 / 只读 / 仿真优先 / 涉及实盘 / 推荐」；无星标数字。  
- [ ] 底部「全部 N 个…」的 N 与 slug 正确。  
- [ ] 卡片点击目标为 `#/{slug}/:id`。

**通用**

- [ ] 浅色 / 深色主题可读。  
- [ ] `npm run build`（含 `vue-tsc`）通过。  
- [ ] 侧栏与发现区使用同一套 slug（与 §10.0 一致）。

### 11.6 建议实现顺序

1. **侧栏 IA**：按 §10.1 替换 `browseNav` 显示名与 path；图标 key 映射；计数归零或改真实数。  
2. **柜台接入数据与文案**：替换 `brokers` 为 §11.2.4；副标题与 `#/brokers`。  
3. **Start here**：`startTabs` + 默认 `guides`；替换精选卡；底部 All N。  
4. **抽数据文件**：`ui/src/data/home-discover.ts`。  
5. **接路由**：列表 / 详情就绪后接 hash 或引入 vue-router；旧 slug 可选重定向。

### 11.7 变更说明

- **v0.6.21**：新增 §11 首页发现区开发规格（Brokers & platforms / Start here）；新增 [assets/home-discover.svg](assets/home-discover.svg)。仅文档。  
- **v0.6.22**：去掉页脚与侧栏用户区上方细横线；用户 pill 上方预留升级 / 指南推广位。  
- **v0.6.23**：侧栏 Browse / Resources 图标改为统一简约 stroke SVG（当时仍按旧英文菜单名）。  
- **v0.6.24**：§11 随侧栏新 IA 更新——上块对齐「柜台接入」；Start here Tab 改为搭建指南（默认）/ 柜台接入 / 命令 / 配置 / 代码示例，接口约定规划中；路由与验收改为新 slug；明确禁止旧参考站菜单名作为现行 Tab。  
- **v0.6.25**：`ui/` 侧栏按 §10.1 落地；Upgrade & guide 打开会员升级弹层（档位 / 周期 / 签到积分 / 结算兑折扣·券 stub）；新增 §10.9。  
- **v0.6.26**：`ui/src` 目录分层（layout / nav / membership / pages / router / api / composables / styles）；vue-router 按 IA slug 挂占位页；侧栏 hover/active/分组样式；会员去掉 Pro+，仅 Lite/Pro/Ultra 并重平衡权益与标价。  
- **v0.6.27**：游客登录/注册入口（顶栏 + 侧栏底）与 Auth 弹层 stub；`useAuth`；签到依赖登录；侧栏/顶栏防误拖；新增 §10.10。  
- **v0.6.28**：首页 Brokers / Start here 按 §11 换 mystabx 数据；`PaidContentCard`（全宽 + 紧凑）；顶栏移除环境芯片并抽出 `EnvStatusChip`；注册/忘记密码邮箱+验证码；微信/飞书官方 SVG。  
- **v0.6.29**：建立产品 **x.y.z** 版本规范（[versioning.md](versioning.md)）与 z 级明细（[changelog.md](changelog.md)）；README 版本表收敛为 x/y 总结。  
- **v0.6.30**：Upgrade / `PaidContentCard` 英文标题改几何无衬线 `--font-sans`（Inter → Hanken）；中文仍 `--font-ui`；去掉这些标题上的 Instrument Serif。  
- **v0.6.31**：顶栏移除游客登录/注册（侧栏底保留）；Auth 微信/飞书换官方方标 SVG 并锁定 20×20；底部 stub 说明改为免责式排版。  
- **v0.6.32**：`SideNavIcon`「柜台接入」短暂改为插头→网关。  
- **v0.6.33**：`SideNavIcon`「柜台接入」对齐 Brokers 参考——古典三角楣 + 三柱 + 基座（同套 stroke 1.75）。  
- **v0.6.34**：Auth / Membership 遮罩关闭改为 pointerdown+up 均在 backdrop（`useBackdropDismiss`），避免选中拖出误关。  
- **v0.6.35**：侧栏 Upgrade + 登录/注册仅游客可见；登录后点用户区打开升级/签到；DEV 本地测试账号预填（`.env.development.local`）。  
- **v0.6.36**：用户卡隐藏退出、头像英文首字母/中文末两字；会员计费加连续包月并默认；弹层间距与柔和表面打磨。  
- **v0.6.37**：用户卡改为 `UserMenu` 弹出层（升级 CTA / 签到 / 邀请 stub / 账户列表 / 退出）；升级再打开 `MembershipModal`。  
- **v0.6.38**：顶栏「量化平台演示」：游客打开 Auth；已登录进入 `#/backend/home` stub 后台首页。  
- **v0.6.42**：门户 docs 子目录浏览（`/api/docs*` + 列表/渲染）；知识平台=门户、量化平台演示=后台；演示入口新标签打开；后台同壳不同侧栏。  
- **v0.6.39**：`UserMenu` 右上角增加关闭（X）按钮。  
- **v0.6.40**：去掉顶栏用户芯片；`UserMenu` 主题子菜单（暗色 / 亮色 / 跟随系统）接入 `useTheme`。  
- **v0.6.41**：仓库许可改为 **GNU AGPL-3.0**（完整 `LICENSE` + README/文档说明）。  
- **v0.6.43**：跟随系统主题加固（`prefers-color-scheme` + 单一 change 监听）。  
- **v0.6.44**：侧栏 / UserMenu 用户名旁会员档位徽章（Lite / Pro / Ultra）。  
- **v0.6.45**：UserMenu 签到改抬头文字按钮；档位徽章分色；Ultra 隐藏升级权益横幅。  
- **v0.6.46**：后台顶栏「返回门户」；档位徽章改为用户名右上角标样式。  
- **v0.6.47**：新增 §12 后台固定侧栏 IA；`backendNavGroups` + `BackendStubPage`；与门户 docs 浏览解耦。  
- **v0.6.50**：MembershipModal 续费提示行固定高度防抖动。  
- **v0.6.51**：会员标价重排（连续包月 < 包月；年费折算更优）；`continuousMonthly` + 动态年费节省角标。

## 12. 后台侧栏信息架构（量化平台演示）

> **v0.6.47**：量化平台演示 = **后台**；知识平台 = **门户**。两者共用 `AppShell`（顶栏 / 侧栏壳层），**侧栏菜单不同**。门户 Browse/Learn 映射 `docs/<slug>/`（§10 / [README.md](README.md)）；后台侧栏为 **代码内固定菜单**，**不**读 docs 子目录、**不**显示文件计数。

### 12.1 与门户的边界

| 项 | 门户（知识平台） | 后台（量化平台演示） |
| --- | --- | --- |
| 壳层 | `AppShell` | 同左 |
| 侧栏数据源 | `browseNav` / `learnNav` + `GET /api/docs` 计数 | `backendHomeNav` + `backendNavGroups`（固定） |
| 路由前缀 | `#/home`、`#/{slug}`、`#/{slug}/{name}` | `#/backend/home`、`#/backend/{module}` |
| 鉴权 | 公开可读；会员 stub 可选 | `requiresAuth`；游客点顶栏「量化平台演示」→ Auth |
| 入口 | 默认站 | 门户顶栏「量化平台演示」→ **新标签**打开；后台顶栏「返回门户」回到知识站 |
| 页面形态 | docs 列表 / markdown 渲染 | 工作台 + 模块 stub（后续接真实行情/交易面板） |

### 12.2 侧栏菜单树（固定）

```
工作台 (backend-home)     #/backend/home

交易 Trading
├── 行情 (backend-markets)       #/backend/markets
├── 交易台 (backend-trading)     #/backend/trading
└── 组合 (backend-portfolio)     #/backend/portfolio

研究 Research
├── 资讯 (backend-news)          #/backend/news
├── 回测 (backend-backtest)      #/backend/backtest
├── 策略 (backend-algo)          #/backend/algo
└── 分析 (backend-analytics)     #/backend/analytics

系统 System
├── 设置 (backend-settings)      #/backend/settings
└── 个人资料 (backend-profile)   #/backend/profile
```

- 实现：`ui/src/components/nav/navConfig.ts`（`backendNavGroups`）+ `SideBar.vue`（`shell === backend` 时渲染）。  
- 路由：`ui/src/router/index.ts` 按 `backendNav` 注册；模块页组件 `BackendStubPage.vue`（占位，可换真页）。  
- 图标复用门户 `SideNavIcon` key；侧栏 **不**传 `show-count`（无 docs 计数）。

### 12.3 逐项说明（壳阶段）

| 分组 | 显示名 | route name | 一句话 | v1 |
| --- | --- | --- | --- | --- |
| — | 工作台 | `backend-home` | 登录后演示首页；会话 / 档位摘要 | 必做壳（已有 `BackendHomePage`） |
| 交易 | 行情 | `backend-markets` | 多市场报价 / 自选 / 看图占位 | 可先做壳 |
| 交易 | 交易台 | `backend-trading` | 下单板、盘口、委托 / 持仓 blotter | 可先做壳 |
| 交易 | 组合 | `backend-portfolio` | 净值、持仓配置、成交摘要 | 可先做壳 |
| 研究 | 资讯 | `backend-news` | 快讯列表 + 详情 | 可先做壳 |
| 研究 | 回测 | `backend-backtest` | 回测任务与结果（接 `engine/`） | 可先做壳 |
| 研究 | 策略 | `backend-algo` | 策略列表 / 实验室入口 | 可先做壳 |
| 研究 | 分析 | `backend-analytics` | 筛选、关系、估值等分析族 | 可先做壳 |
| 系统 | 设置 | `backend-settings` | 主题、密度、凭证摘要、关于 | 可先做壳 |
| 系统 | 个人资料 | `backend-profile` | 账号 / 会话；退出登录入口可复用 UserMenu | 可先做壳 |

### 12.4 非目标（本阶段）

- 后台侧栏项 ↔ `docs/<slug>/` 映射或计数。  
- RBAC / 多租户菜单裁剪（参考实现仍为单操作者）。  
- 把门户 Browse「行情 / 交易 / 回测」与后台「行情 / 交易台 / 回测」合并为同一路由（显示名可近，path 必须分前缀）。

### 12.5 验收

- [ ] 登录后新标签打开 `#/backend/home`，侧栏为 §12.2 固定树（交易 / 研究 / 系统分组）。  
- [ ] 点击各模块进入 `#/backend/...` stub，文案标明「后台」且路径正确。  
- [ ] 后台侧栏无 docs 文件计数；切换门户后 Browse 计数仍来自 `/api/docs`。  
- [ ] 顶栏在后台显示「返回门户」，在门户显示「量化平台演示」。
