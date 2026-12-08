# 产品设计

| 项 | 值 |
| --- | --- |
| 版本 | v0.6.23 |
| 日期 | 2026-12-08（Asia/Shanghai） |
| 状态 | v0.6.12 重新定位为「面向所有人的期货量化系统搭建知识平台」；侧栏信息架构（§10）按知识目录重写；本仓库为平台下的开源参考实现（Vue 3 + C++ API + CTP）。**v0.6.16 深化 §10 每个侧栏菜单项的功能规划**（是什么 / 列表页 / 详情页 / 与期货量化搭建的关系 / 优先级），新增 §10.7 侧栏底部推广位、§10.8 公共页面要素（仅文档）。**v0.6.21 新增 §11 首页发现区开发规格**（Brokers & platforms / Start here：文案定稿、布局、数据模型、v1 条目清单、Tab 启用规则、徽章语义、路由约定、验收标准与实现顺序；仅文档）。**v0.6.22 去掉页脚与侧栏底部分隔线；用户区上方预留升级/指南推广位**。**v0.6.23 侧栏图标统一为简约 stroke SVG 套件** |

## 1. 一句话定位

mystabx 是**面向所有人的期货量化系统搭建知识平台**：任何人都可以在这里浏览、学习并动手搭建国内期货市场（CTP）量化交易系统，内容覆盖架构、CTP 接入、策略与技能、经纪商对接、命令与代码库等可复用的构建块。mystabx 仓库本身是平台下的**开源参考实现**（Vue 3 浏览器界面 + C++ `server_api`（Drogon，REST / WebSocket）+ CTP `mystabx-md-feed`），用来示范「一个期货量化系统怎么搭」，而不是只给本人使用的交易软件。

## 2. 目标用户

| 用户 | 需求 | 访问方式 |
| --- | --- | --- |
| 学习者 / 入门者 | 了解期货量化系统由哪些部分组成，从哪里开始 | 公开阅读，无需账号 |
| 开发者 / 量化研究者 | 查找可复用的技能、代码库、CTP 对接指南，照着参考实现搭建自己的系统 | 公开阅读 + 克隆开源仓库 |
| 贡献者 | 补充文档、技能、经纪商对接说明、示例项目 | 通过开源仓库（Git）提交，不引入平台内权限体系 |

## 3. 产品目标

1. **知识可浏览**：按侧栏目录（Home / BROWSE / RESOURCES）组织内容，每类资源有说明、适用场景与接入 / 使用指南。  
2. **构建块可复用**：Skills、Libraries、Commands、Hooks 等以教程化、模板化的方式提供，人人可学、可复制、可改造。  
3. **有可运行的参考实现**：Vue 3 + C++ API + CTP 的开源实现与架构文档作为「标准答案」之一，读者可以本地跑起来并对照学习。  
4. **经纪商对接讲清楚**：SimNow、宏源仿真、实盘 CTP 的前置、凭证、环境隔离与差异，作为核心知识内容。  
5. **从零到仿真再到实盘的路径**：通过 Learn、Collections 与 The Playbook 给出系统化的学习与搭建路线。

## 4. 范围（In Scope，v1）

**知识平台（产品主体）**

| 模块 | 能力摘要 |
| --- | --- |
| 平台首页 Home | 精选内容、入门路径、最近更新、热门 Brokers / Skills / Libraries |
| 资源目录 BROWSE | MCP servers、Skills、Agents、Commands、Hooks、Settings、Plugins、Libraries、Brokers、Collections 的目录页与详情页（见 §10） |
| 学习资源 RESOURCES | Learn（系统化学习）、Community（社区入口）、The Playbook（从零搭建到仿真 / 实盘的操作手册） |
| 搜索 | 跨目录搜索资源（当前首页已有搜索框样式，快捷键 ⌘K） |

**开源参考实现（平台下的一个内容与示例）**

| 模块 | 能力摘要 |
| --- | --- |
| 行情 | CTP 行情订阅、归一化；经 `mystabx-md-feed` → `server_api` → WebSocket `/ws/md` 推送到 Vue |
| 交易 | 报单、撤单、持仓、成交、资金；仿真 / 实盘通道隔离 |
| 风控 | 盘前检查（资金、限价偏离、手数、自成交风险、交易时段等 Guardian 风格规则），在 C++ 后端执行 |
| 回测 | C++ 引擎：历史数据、撮合假设、绩效指标 |
| 配置 / 审计 | 账户前置、合约表、策略参数；关键操作与回报落本地日志 / 库 |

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

## 6. 模块清单（产品视角）

```
知识平台（Vue 3，浏览器，公开只读）
├── Home            平台首页：精选、入门路径、最近更新、热门资源
├── BROWSE
│   ├── MCP servers  可接入的 MCP / 工具服务目录
│   ├── Skills       可复用技能 / 教程化能力包
│   ├── Agents       量化 / 研究代理方案与模板
│   ├── Commands     常用命令与操作指令清单
│   ├── Hooks        事件钩子模式与示例
│   ├── Settings     站点 / 本地搭建的配置指南
│   ├── Plugins      插件 / 扩展目录
│   ├── Libraries    代码库、指标库、示例项目、模板仓库
│   ├── Brokers      期货公司 / 仿真 / 实盘 CTP 接入知识
│   └── Collections  精选合集（入门路径、实盘清单、策略专题）
└── RESOURCES
    ├── Learn        系统化学习
    ├── Community    社区
    └── The Playbook 从零搭建到仿真 / 实盘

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

## 7. 关键体验约束

**知识平台**

- **公开可读**：目录与内容默认可被任何人浏览，不要求登录。  
- **内容可追溯**：每条资源标注来源（本仓库文档、参考实现代码、外部项目）与更新时间。  
- **风险提示**：涉及实盘、自动化下单的内容需附风险提示；平台不构成投资建议。  
- **红涨绿跌**：默认国内期货配色；品牌资源在 `brand/`。

**开源参考实现**

- **CTP 异步**：登录、结算确认、报单回报均异步；界面只反映后端状态机，通过 WebSocket 推送更新，不自行推断登录时序。  
- **连接状态**：浏览器与后端之间断线时，界面必须明确提示并自动重连；重连后先拉一次全量快照，再接增量推送。  
- **仿真 ≠ 实盘**：仿真与实盘的前置、凭证、配置隔离，界面常驻环境标识；行情延迟可区分。  
- **失败可见**：风控拒单、柜台拒单、后端断线重连必须有明确提示与日志。  
- **运行边界**：单操作者本机运行，默认只监听回环地址；这里的「单操作者 / 无 RBAC」指参考实现的运行时，不代表知识平台只服务一个人。

## 8. 成功标准（重建阶段）

- 文档定位清晰：产品叙事以「面向所有人的期货量化系统搭建知识平台」为主；参考实现、文档与目录式资源挂在平台之下。  
- 侧栏信息架构（§10）完整，每个目录项有含义、内容与优先级。  
- 参考实现可按架构文档独立推进：C++ 后端 HTTP/WS 最小服务 + Vue 页面连通，再 CTP 仿真行情，再下单 / 风控，再回测；这些成果作为平台上的教程与示例内容。

## 9. 相关文档

- [architecture.md](architecture.md) — 技术分层、API、进程与线程模型  
- [../README.md](../README.md) — 仓库入口与布局  
- [assets/sidebar-ia.svg](assets/sidebar-ia.svg) — 侧栏信息架构与功能规划示意（§10）
- [assets/home-discover.svg](assets/home-discover.svg) — 首页发现区（Brokers & platforms / Start here）开发规格示意（§11）

## 10. 侧栏信息架构与功能规划

> 来源：用户提供的侧栏截图（红框标出 BROWSE + RESOURCES），结构与参考站（quant.land / quants.md 风格）、当前 Vue 首页（v0.6.9 起克隆）的侧栏一致。本节**保留侧栏的分组与英文菜单名**，逐项定义为 mystabx 知识平台的内容目录与页面功能。  
> 原则：mystabx 是**面向所有人的期货量化系统搭建知识平台**，信息架构类似「可浏览的知识 + 构建块目录」，主题聚焦国内期货量化、CTP、系统架构、技能与经纪商对接。交易终端能力（行情、下单、风控、回测）作为**可搭建的内容与参考实现**出现在各目录中，而不是平台本身的用途。  
> v0.6.16：§10.3 深化为「每个菜单项具体提供什么功能」（是什么 / 列表页 / 详情页 / 与期货量化搭建的关系 / 优先级），新增 §10.7 侧栏底部推广位与 §10.8 公共页面要素。

### 10.1 侧栏菜单树

```
Home  平台首页
BROWSE
├── MCP servers   可对接的外部工具 / 数据 / 模型服务目录        计数（条目数）
├── Skills        可复用搭建技能包                              计数
├── Agents        自动化代理方案 / 工作流                       计数
├── Commands      命令行与控制台常用操作模板                    计数
├── Hooks         事件钩子模式与模板                            计数
├── Settings      本地搭建与站点配置指南                        计数
├── Plugins       插件 / 扩展目录                               计数
├── Libraries     代码库、指标库、示例项目、模板仓库            计数
├── Brokers       期货公司 / 仿真 / 实盘 CTP 接入知识           计数
└── Collections   编辑整理的专题合集                            计数
RESOURCES
├── Learn         系统化学习路径
├── Community     社区入口
└── The Playbook  从零搭建 → 仿真 → 实盘前检查的操作手册        徽章 Ebook
──────────────
底部推广卡（可选） The Mystabx Playbook → 跳转 The Playbook 页
底部              用户信息占位（公开站点，不代表账号 / 权限）
```

- 计数：当前 Vue 侧栏已有计数样式（`ui/src/App.vue` 的 `browseNav`），但数字仍是参考站样例（MCP servers 102、Skills 59、Agents 55 等），需要改为 mystabx 各目录的真实条目数；壳页面没有条目时显示 0 或不显示计数。
- 配套示意：[assets/sidebar-ia.svg](assets/sidebar-ia.svg)

### 10.2 优先级口径

| 标记 | 含义 |
| --- | --- |
| **v1 必做** | 知识平台 v1 必须有可浏览的内容页（列表 + 详情），读者能从中学到并照做 |
| **v1 可先做壳** | v1 侧栏出现该项并可进入，页面为占位、少量静态条目或「即将上线」 |
| **后期** | v1 不做；侧栏可显示（置灰或标「规划中」），不承诺时间 |

v1 优先菜单：**Home、Skills、Brokers、Learn、The Playbook**。壳页面：MCP servers、Commands、Settings、Libraries、Collections。后期：Agents、Hooks、Plugins、Community。

### 10.3 逐项功能规划

每个菜单项按统一结构说明：

| 维度 | 说明 |
| --- | --- |
| 是什么 | 一句话定义 |
| 列表页 | 读者进入该菜单首先看到的页面：筛选、标签、排序、计数 |
| 详情页 | 单个条目的正文结构、示例、下载 / 克隆、关联条目 |
| 与期货量化搭建的关系 | 对「搭一套期货量化系统」具体有什么用（举例） |
| 优先级 | v1 必做 / v1 可先做壳 / 后期 |

#### Home — 平台首页

- **优先级**：**v1 必做**
- **是什么**：知识平台的落地页，帮助任何人快速知道「这里有什么、从哪开始」。
- **列表页（首页区块）**：
  - Hero：一句话定位「面向所有人的期货量化系统搭建知识平台」+ 全局搜索框（⌘K，当前首页已有）+ 「从这里开始」「查看参考实现」两个入口。
  - 入门路径：4–5 步横向路径卡——认识系统 → 本地跑起参考实现 → 接通仿真行情 → 仿真交易闭环 → 回测与实盘前检查；每步链接到 Learn / The Playbook / Skills 对应条目。
  - 精选内容：编辑挑选的 3–6 条（如宏源仿真对接、接 CTP 行情 Skill、架构文章）。
  - 目录入口卡：按 BROWSE / RESOURCES 展示各目录卡 + 条目数（当前首页已有 Brokers 卡片区与分类标签页布局）。
  - 热门资源：热门 Brokers / Skills / Libraries 卡片（名称、简介、标签、条目数）。
  - 最近更新：按更新日期排序的资源与文档列表（标题、类型、日期）。
  - 参考实现入口：链接到开源仓库与本机启动说明（`start.sh`）。
- **详情页**：Home 本身不设详情页，所有区块都链接到各目录的列表页或详情页。
- **与期货量化搭建的关系**：让新手 30 秒内知道从哪里开始，让开发者直接找到 CTP 对接、技能包与代码库。
- **v1 内容清单**：定位文案、一条入门路径、精选 3 条、目录入口卡、最近更新（来自仓库变更记录）。

#### BROWSE

##### MCP servers — 可对接的外部工具 / 数据 / 模型服务目录

- **优先级**：**v1 可先做壳**
- **是什么**：可以接到期货量化研究与搭建流程里的 **MCP / 外部服务目录**，包括行情与历史数据、资讯、模型（LLM）与自动化工具，并给出接入说明。
- **列表页**：
  - 卡片：名称、一句话简介、类型标签、来源（官方 / 社区 / 本仓库）、更新时间、是否需要凭证。
  - 筛选标签：行情、历史数据 / K 线、资讯与研报、模型（LLM）、自动化 / 通知、开发工具。
  - 排序：精选、最近更新、名称；顶部显示条目数。
  - 空态：壳阶段显示「规划中」与 2–3 个示例条目（例如「CTP 行情只读 MCP：把 `server_api` 的 `/ws/md` / REST 行情包装成 MCP 工具」）。
- **详情页**：
  - 概述：这个服务做什么、适合谁。
  - 能力清单：提供哪些工具 / 资源（如查询最新 tick、拉取历史 K 线、生成研究报告）。
  - 接入配置：安装方式、客户端配置片段（可复制）、需要的凭证及其本地保存约定。
  - 示例调用：一条示例请求与预期结果。
  - 安全与风险：只读优先；涉及下单的能力必须经风控，默认只在仿真环境讲解。
  - 关联条目：相关 Skills、Libraries、Brokers。
- **与期货量化搭建的关系**：让读者用 AI 助手 / 外部工具读取参考实现的行情、回测结果或文档，辅助研究与搭建，而不必自己写对接代码。
- **边界**：MCP 是知识平台的一个内容目录，v1 不承诺提供自建 MCP 服务。

##### Skills — 可复用搭建技能包

- **优先级**：**v1 必做**
- **是什么**：面向「搭建期货量化系统」某个具体环节的**可复用、步骤化技能包**，人人可学、可复制、可改造。
- **列表页**：
  - 卡片：技能名、目标（一句话）、难度（入门 / 进阶 / 实战）、所需时间、标签、关联目录数。
  - 筛选标签：接行情、接交易 / 下单、风控、回测、策略、因子 / 指标、部署与运维。
  - 排序：推荐路径顺序、最近更新、难度。
  - 条目数显示在标题旁与侧栏计数。
- **详情页**（正文结构）：
  1. 目标与产出：完成后能得到什么（例如「浏览器里看到玉米主力实时行情」）。
  2. 前置条件：环境、依赖、账号（仿真）、需要先读的 Learn 章节。
  3. 步骤：编号步骤，每步配命令 / 代码 / 配置片段与预期结果。
  4. 示例：可复制的代码与配置（如 `deploy/config/md.toml.example`）。
  5. 验证：如何确认做对了（健康检查、日志、界面状态）。
  6. 常见问题与排错。
  7. 下载 / 克隆：指向参考实现仓库路径或示例文件。
  8. 关联条目：Brokers、Libraries、Commands、The Playbook 章节、Learn 课程。
- **与期货量化搭建的关系（示例条目）**：
  - 接 CTP 行情：登录行情前置 → 订阅合约 → 归一化 → 经 `mystabx-md-feed` → `server_api` → `/ws/md` 推送到 Vue。
  - 接 CTP 交易：登录、结算确认、报单 / 撤单、委托与成交回报。
  - 写策略：策略结构、信号定义、参数化。
  - 回测：数据准备、撮合假设、绩效指标解读。
  - 风控检查：Guardian 盘前检查（资金、限价偏离、手数、自成交风险、交易时段）。
- **v1 内容清单**：至少 3 个完整技能——接 CTP 行情、本地启动参考实现、风控检查清单。

##### Agents — 自动化代理方案 / 工作流

- **优先级**：**后期**（v1 可在侧栏显示为占位）
- **是什么**：可参考或复现的**自动化代理方案与工作流**，例如研究助手、系统巡检、日报生成。
- **列表页**：
  - 卡片：代理名、用途、自动化程度（辅助 / 半自动 / 全自动）、依赖的 MCP servers / Skills、风险等级。
  - 筛选标签：研究、巡检与监控、报告、数据整理、交易辅助（仅仿真）。
- **详情页**：
  - 方案介绍：做什么、输入 / 输出、触发方式（定时 / 事件 / 手动）。
  - 工作流图：步骤与依赖的工具。
  - 模板：可复制的提示词 / 配置 / 代码。
  - 运行方式：本地运行步骤与所需凭证。
  - 风险说明：自动化交易类代理默认只在仿真环境演示，附风险提示。
  - 关联条目：MCP servers、Skills、Hooks。
- **与期货量化搭建的关系**：把重复工作自动化，如每日检查行情连接与日志、汇总回测结果生成报告、回答「某个模块在哪」的研究助手。

##### Commands — 命令行与控制台常用操作模板

- **优先级**：**v1 可先做壳**
- **是什么**：操作手册式的**常用命令与控制台操作模板**，帮助读者在本地搭建、启动和排查期货量化系统。
- **列表页**：
  - 条目行：命令名、一行命令（等宽字体、一键复制）、用途、适用平台（macOS / Linux）。
  - 分组 / 标签：环境检查、构建、启动 / 停止、行情、前端、排查与日志。
  - 搜索：按命令或用途过滤。
- **详情页**：
  - 用途与适用场景。
  - 命令全文与参数说明。
  - 预期输出示例。
  - 常见错误与处理。
  - 关联条目：Settings（配置项）、Skills、The Playbook 对应章节。
- **与期货量化搭建的关系（示例）**：
  - `./start.sh check`（依赖与就绪检查）、`./start.sh`（api → ui）、`./start.sh stop`。
  - CMake 配置与编译 C++ `server_api`、`mystabx-md-feed`。
  - `GET /api/health` 健康检查；订阅玉米主力 `ws://127.0.0.1:8080/ws/md?inst=c2705`。
  - `npm install`、Vite 开发服务。

##### Hooks — 事件钩子模式与模板

- **优先级**：**后期**
- **是什么**：**事件钩子模式与示例模板**——当系统里发生某类事件时，如何异步触发后续动作（知识 + 模板）。
- **列表页**：
  - 卡片：钩子名、触发事件、动作类型（记录 / 通知 / 计算 / 风控）、适用环境。
  - 筛选标签：行情事件、委托 / 成交回报、连接事件（断开 / 重连）、风控事件、定时事件。
- **详情页**：
  - 事件说明：事件从哪来（CTP 回调 → C++ 后端 → WebSocket 推送）。
  - 模式说明：如何在不阻塞交易主路径的情况下异步处理。
  - 模板代码 / 伪代码与配置。
  - 注意事项：幂等、顺序、失败重试。
  - 关联条目：Skills、Agents、Libraries。
- **与期货量化搭建的关系（示例）**：
  - 成交回报后：写入交易日志、更新统计。
  - 断线重连后：重新订阅、拉取全量快照再接增量。
  - 风控触发后：告警通知、记录拒单原因。

##### Settings — 本地搭建与站点配置指南

- **优先级**：**v1 可先做壳**
- **是什么**：**配置指南与配置模板库**，讲清本地搭建参考实现与站点展示需要哪些配置；它不是个人交易终端的设置面板，也不涉及完整 RBAC。
- **列表页**：
  - 条目：配置主题、涉及文件、适用环境（本地 / 仿真 / 实盘）。
  - 分组 / 标签：端口与地址、行情源、CTP 环境、前端展示、部署。
- **详情页**：
  - 配置项表格：字段、含义、默认值、示例值、是否敏感。
  - 配置模板：`deploy/config/*.toml.example`，可复制；本机 `*.local.toml` 凭证不入库。
  - 切换步骤：例如 mock / CTP 行情源切换、仿真 / 实盘 profile 切换。
  - 常见错误。
  - 关联条目：Brokers（各柜台差异）、Commands。
- **与期货量化搭建的关系（示例）**：
  - 端口（API 8080、UI 5173）、API 地址。
  - 行情合约（如玉米主力 `c2705`）、mock / CTP 行情源。
  - 仿真 / 实盘 profile 与环境标识。
  - 站点展示：主题（浅色 / 深色，当前首页已有主题切换）、红涨绿跌配色。

##### Plugins — 插件 / 扩展目录

- **优先级**：**后期**
- **是什么**：期货量化系统可用的**插件 / 扩展目录**，用于扩展数据源、图表、导出、自动化等能力。
- **列表页**：
  - 卡片：插件名、扩展点、兼容的技术栈（Vue / C++ / Python）、来源、许可证。
  - 筛选标签：数据源、图表与可视化、导出（CSV / Excel / PDF）、通知、策略组件。
- **详情页**：
  - 功能介绍、扩展点与安装方式。
  - 使用示例与截图。
  - 兼容性与版本。
  - 安全与风险提示。
  - 关联条目：Libraries、MCP servers。
- **与期货量化搭建的关系**：在不改核心代码的前提下扩展参考实现，例如增加一个 K 线图表组件、导出回测结果。

##### Libraries — 代码库、指标库、示例项目、模板仓库

- **优先级**：**v1 可先做壳**
- **是什么**：可复用的**代码与项目资产库**，读者可以浏览、克隆、改造。
- **列表页**：
  - 卡片：名称、简介、类型（代码库 / 指标库 / 示例项目 / 模板仓库）、语言（C++ / TypeScript / Vue）、许可证、更新时间。
  - 筛选标签：参考实现模块、指标、策略示例、数据、模板。
  - 排序：精选、最近更新、名称。
- **详情页**：
  - 概述与适用场景。
  - 目录结构与关键模块说明。
  - 快速开始：克隆 / 下载、构建与运行命令。
  - 代码讲解：关键片段与数据流。
  - 关联条目：Skills（如何使用）、Commands（构建命令）、Learn。
- **与期货量化搭建的关系（示例）**：
  - mystabx 参考实现各模块：`api/`、`gateway/`、`marketdata/`、`risk/`、`engine/`、`catalog/`、`schemas/`。
  - 指标库：技术指标定义、参数与实现。
  - 示例项目：最小行情订阅、最小回测。
  - 模板仓库：项目骨架、配置模板（`deploy/config/*.example`）。

##### Brokers — 期货公司 / 仿真 / 实盘 CTP 接入知识

- **优先级**：**v1 必做**（核心知识）
- **是什么**：期货公司与 **CTP 柜台接入知识库**，帮助读者理解并完成仿真 / 实盘对接，看清各柜台的差异。
- **列表页**：
  - 卡片：柜台 / 期货公司名、环境（仿真 / 实盘）、接口类型（CTP 等）、支持平台（macOS / Linux / Windows）、关联资源数（当前首页已有 Brokers 卡片区布局）。
  - 筛选标签：仿真、实盘、行情、交易、平台。
  - 对比入口：选择两个柜台查看差异。
- **详情页**：
  - 概述：柜台是什么、适合谁、如何申请账号。
  - 连接信息：行情前置、交易前置、BrokerID 等公开字段（可入库）；凭证字段只说明约定，不展示真实值。
  - 接入步骤：SDK 准备 → 配置 → 登录 → 结算确认 → 订阅 / 报单。
  - 差异说明：仿真与实盘在前置地址、交易时段、结算、权限上的差异；环境隔离原则。
  - 参考实现示例：`mystabx-md-feed` 如何连接宏源仿真行情并通过管道交给 `server_api`，再经 WebSocket 推送到浏览器。
  - 常见问题与排错。
  - 关联文档：[ctp-hongyuan.md](ctp-hongyuan.md)、[ctp-md-ws.md](ctp-md-ws.md)、[../third_party/ctp/README.md](../third_party/ctp/README.md)。
  - 关联条目：Skills（接 CTP）、Settings（配置模板）、The Playbook 第 3–5 章。
- **与期货量化搭建的关系（示例条目）**：宏源仿真（当前参考实现优先）、SimNow、各期货公司实盘 CTP。
- **v1 内容清单**：宏源仿真、SimNow 两个条目 + 仿真 vs 实盘差异表。

##### Collections — 编辑整理的专题合集

- **优先级**：**v1 可先做壳**
- **是什么**：编辑整理的**专题合集**，把多个目录（Skills、Libraries、Brokers、Learn 等）的资源按主题串起来。
- **列表页**：
  - 卡片：合集名、主题简介、包含条目数、封面 / 图标。
  - 筛选标签：入门、仿真到实盘、策略专题、工程与部署。
- **详情页**：
  - 合集介绍：面向谁、读完能做到什么。
  - 有序条目列表：每条显示来源目录、标题、一句话说明、预计用时。
  - 关联 Learn 路线 / Playbook 章节。
- **与期货量化搭建的关系（示例合集）**：
  - 入门路径合集：从零搭建的推荐阅读与动手顺序。
  - 仿真到实盘合集：上实盘前的检查项与相关指南。
  - 策略专题合集：趋势跟踪、套利、日内等专题的技能、代码库与回测示例。

#### RESOURCES

##### Learn — 系统化学习路径

- **优先级**：**v1 必做**
- **是什么**：**系统化学习**入口，按主题与难度组织的课程式内容，回答「期货量化系统由哪些部分组成、为什么这样设计」。
- **列表页**：
  - 学习路线卡：入门 / 进阶 / 实战，显示章节数与预计时长。
  - 主题分组：期货与 CTP 基础、系统架构、策略与回测、风控、部署与运维。
  - 进度提示：后期可加（需要轻量账号或本地存储），v1 不做。
- **详情页（课程 / 章节）**：
  - 学习目标。
  - 正文讲解 + 图示（如 [architecture-overview.svg](assets/architecture-overview.svg)、[marketdata-delivery.svg](assets/marketdata-delivery.svg)、[marketdata-flow.svg](assets/marketdata-flow.svg)）。
  - 动手练习：链接到对应 Skills。
  - 小结与自测问题。
  - 上一章 / 下一章导航；关联条目。
- **与期货量化搭建的关系**：
  - 期货与 CTP 基础：合约、交易所、交易时段、CTP 接口模型。
  - 系统架构：Vue 3 + C++ API + CTP 的分层、进程与数据流（参考 [architecture.md](architecture.md)）。
  - 策略与回测、风控基础。
- **v1 内容清单**：一条「入门」路线，覆盖期货与 CTP 基础 + 参考实现架构两章。

##### Community — 社区

- **优先级**：**后期**
- **是什么**：面向所有学习者与开发者的**社区入口**。
- **列表页（入口页）**：
  - 入口卡：代码仓库、Issue / Discussions、贡献指南、问答与经验分享。
  - 最近讨论 / 最新贡献（后期）。
- **详情页**：不设站内详情页，跳转到对应代码托管平台。
- **与期货量化搭建的关系**：读者交流 CTP 对接问题、分享搭建经验、贡献技能与经纪商对接说明。
- **边界**：v1 不引入平台账号体系；交流依托代码托管平台。

##### The Playbook — 从零搭建到仿真 / 实盘的操作手册

- **优先级**：**v1 必做**
- **是什么**：电子书式的**操作手册**（侧栏带 **Ebook** 徽章），带任何人从零搭建期货量化系统，一路走到仿真，再到实盘前检查。
- **列表页（目录页）**：
  - 手册封面 / 简介、章节目录（编号 + 标题 + 一句话 + 预计用时）。
  - 下载入口：电子书（PDF 等）下载按钮（内容就绪后开放）。
  - 配套资源：参考实现仓库、配置模板。
- **详情页（章节）**：
  - 本章目标、步骤（编号）、命令 / 配置示例、验证方法、检查清单（可勾选样式）、风险提示。
  - 上一章 / 下一章导航；关联 Skills / Brokers / Settings。
- **内容规划（章节 / 检查清单）**：
  1. 认识系统：整体架构与各模块职责。
  2. 环境准备：依赖、构建 C++ `server_api`、`./start.sh` 启动与停止。
  3. 期货开户与仿真申请：取得宏源仿真 / SimNow 的账号与前置。
  4. 配置 CTP：填写本机 `*.local.toml`，选择仿真 profile。
  5. 接通仿真行情：确认 `/ws/md` 来源为 CTP。
  6. 仿真交易闭环：下单 → 风控检查 → 柜台回报 → 委托 / 成交 / 持仓核对。
  7. 回测与复盘：用历史数据验证策略，查看日志。
  8. 上实盘前检查：环境标识、风控规则、实盘确认、资金与手数上限、风险提示。
- **命名**：手册统一称 **The Playbook** / **The Mystabx Playbook**；当前 Vue 首页侧栏底部推广卡与页面推广区仍写着参考站的「The Claude Quant Playbook」，后续替换为 mystabx 自己的命名（见 §10.7）。

### 10.4 优先级与功能汇总

| 分组 | 侧栏项 | 一句话功能 | 列表页要点 | 详情页要点 | 优先级 |
| --- | --- | --- | --- | --- | --- |
| 顶部 | Home | 平台首页：精选、入门路径、最近更新、热门资源 | 入门路径、精选、目录入口卡、最近更新 | 无（链接到各目录） | **v1 必做** |
| BROWSE | MCP servers | 可对接的外部工具 / 数据 / 模型服务目录 | 类型标签（行情 / 历史数据 / 资讯 / 模型 / 自动化） | 能力清单、接入配置、示例调用、安全说明 | v1 可先做壳 |
| BROWSE | Skills | 可复用搭建技能包（接行情、下单、回测、风控、因子） | 难度、标签、推荐顺序 | 目标、前置、步骤、示例、验证、排错、克隆、关联 | **v1 必做** |
| BROWSE | Agents | 自动化代理方案 / 工作流（研究助手、巡检、报告） | 用途、自动化程度、风险等级 | 工作流、模板、运行方式、风险说明 | 后期 |
| BROWSE | Commands | 命令行与控制台常用操作模板 | 分组、一键复制、平台 | 参数、预期输出、常见错误 | v1 可先做壳 |
| BROWSE | Hooks | 事件钩子模式与模板（成交回报、断线重连、风控触发） | 触发事件、动作类型 | 事件来源、模式、模板、注意事项 | 后期 |
| BROWSE | Settings | 本地搭建与站点配置指南（非完整 RBAC） | 配置主题、涉及文件、环境 | 配置项表、模板、切换步骤 | v1 可先做壳 |
| BROWSE | Plugins | 插件 / 扩展目录 | 扩展点、兼容技术栈、许可证 | 安装、示例、兼容性、安全 | 后期 |
| BROWSE | Libraries | 代码库、指标库、示例项目、模板仓库 | 类型、语言、许可证 | 目录结构、快速开始、代码讲解、克隆 | v1 可先做壳 |
| BROWSE | Brokers | 期货公司 / SimNow / 宏源等 CTP 接入知识与差异 | 环境（仿真 / 实盘）、平台、对比入口 | 连接信息、接入步骤、差异说明、排错 | **v1 必做** |
| BROWSE | Collections | 编辑整理的专题合集（入门、仿真到实盘、策略专题） | 主题标签、条目数 | 有序条目列表、关联路线 | v1 可先做壳 |
| RESOURCES | Learn | 系统化学习路径（期货与 CTP 基础、架构、策略与风控） | 入门 / 进阶 / 实战路线 | 章节正文、图示、练习、上下章 | **v1 必做** |
| RESOURCES | Community | 社区入口（仓库、Discussions、贡献指南） | 入口卡 | 跳转外部 | 后期 |
| RESOURCES | The Playbook | 从零搭建 → 仿真 → 实盘前检查的操作手册（Ebook） | 章节目录、电子书下载 | 章节步骤、检查清单、风险提示 | **v1 必做** |

### 10.5 参考实现的交易能力如何作为内容出现

参考实现中的交易能力不作为侧栏一级项，而是作为**可学习、可搭建的内容**分布在各目录：

| 参考实现能力 | 在知识平台中的位置 | 内容形式 |
| --- | --- | --- |
| 行情（CTP → md-feed → `server_api` → `/ws/md` → Vue） | Learn（架构）、Brokers（行情对接）、Commands（订阅命令）、Libraries（代码说明） | 架构图、对接指南、命令清单、代码讲解 |
| 交易（报单、撤单、委托、成交、持仓） | Skills（接 CTP / 下单步骤）、The Playbook（仿真交易闭环） | 教程、检查清单 |
| 风控（Guardian 盘前检查） | Skills（风控检查）、Collections（实盘清单） | 规则说明、检查清单 |
| 回测 | Skills（回测步骤）、Libraries（示例项目） | 教程、示例代码 |
| 配置 / 环境隔离 | Settings（配置指南）、Brokers（仿真 / 实盘差异） | 配置模板、差异说明 |
| 审计 / 日志 | The Playbook（复盘）、Hooks（事件记录示例） | 操作步骤、模板 |

### 10.6 与当前首页的关系

- 当前 Vue 首页（v0.6.9 克隆，v0.6.10 起调整顶栏、页脚与品牌；**v0.6.20** 起浅色页底极淡浅蓝渐变、顶栏始终 sticky 常显（离开页顶后毛玻璃）、favicon 为 BX+红笔触；去掉侧栏竖线与顶栏双横线；**v0.6.22** 去掉页脚与侧栏用户区上方细横线，并在用户 pill 上方预留升级/指南推广位；**v0.6.23** 侧栏菜单图标抽成 `ui/src/SideNavIcon.vue`，统一 24×24 / stroke 1.75 / round 的简约线框套件；hero 左右分栏 + 知识库中文原文（含风险声明，「国内期货市场（CTP）」），右侧单一字标；环境芯片按宏源 `env_mode`/`trading_env` 显示仿真/实盘）沿用了参考站的侧栏与资源库布局；侧栏计数与下方卡片内容仍有参考站样例，需要逐步替换为 mystabx 自己的期货量化内容。
- 参考站本身就是「知识 / 资源目录」形态，与本次定位一致；区别在于 mystabx 聚焦**国内期货量化系统搭建**，并以本仓库的 Vue 3 + C++ API + CTP 参考实现作为核心示例。
- 本节是产品规划；hero 文案已与 §1 对齐。后续建议顺序：先做 Home、Skills、Brokers、Learn、The Playbook 的内容页，再补壳页面，后期项置灰或标「规划中」。
- 首页 hero 下方两块「Brokers & platforms」与「Start here」的可开发规格见 [§11](#11-首页发现区开发规格brokers--platforms--start-here)。

### 10.7 侧栏底部与推广位

| 位置 | 截图 / 当前状态 | 规划 |
| --- | --- | --- |
| 侧栏导航内推广卡（`.side-book`） | 「The Claude Quant Playbook · Get the ebook」 | **可选推广位**，改为 **The Mystabx Playbook**（从零搭建期货量化系统：仿真 → 实盘前检查），点击进入 The Playbook 页；不沿用参考站产品名。可按运营需要显示或隐藏 |
| 侧栏用户区上方推广位（`.side-promo`） | **v0.6.22** 已预留占位卡（Upgrade & guide → `#/playbook`）；去掉用户 pill 上方细横线 | 固定在侧栏底部、用户 pill 之上；承接升级说明 / 搭建指南 / Playbook 入口；文案与链接后续替换为正式内容，可按运营需要显示或隐藏 |
| 页面中部推广区 / 右侧栏图书卡 | 当前 Vue 首页仍有「The Claude Quant Playbook」文案与封面 | 同上，统一为 The Mystabx Playbook；封面后续替换为 mystabx 自有设计 |
| 侧栏底部用户信息 | 用户信息占位 | 公开站点的占位；v1 不引入账号体系，后期如需收藏 / 评论再考虑轻量账号 |

### 10.8 公共页面要素（跨菜单）

- **面包屑**：Home › 分组（BROWSE / RESOURCES）› 目录 › 条目标题。
- **目录通用元信息**：标题、一句话简介、标签、难度 / 适用环境（仿真 / 实盘）、来源、更新日期、许可证（代码类）。
- **操作**：复制代码 / 命令、克隆仓库、下载（模板、电子书）。
- **关联条目**：详情页底部按目录列出相关 Skills / Brokers / Libraries 等，形成「学习 → 动手 → 对接」的跳转链。
- **风险提示**：涉及实盘、自动化下单的页面固定显示「仅供学习，不构成投资建议；实盘前请先在仿真环境验证」。
- **搜索**：全局搜索（⌘K）跨目录检索，结果标注所属目录。
- **来源可追溯**：每条内容标注来自本仓库文档、参考实现代码或外部项目。

## 11. 首页发现区开发规格（Brokers & platforms / Start here）

> 来源：用户提供的首页截图，红框标出 hero 下方的两块「Brokers & platforms」与「Start here」。这两块沿用参考站（quant.land / quants.md 风格）的布局，但卡片内容仍是参考站样例（TradingView、Hyperliquid、Alpaca、加密交易所等）。本节把两块写成**可直接开发的规格**：布局不变，内容全部换成 mystabx 期货量化知识平台的内容。  
> 本节只规划文档；`ui/` 代码按本节实现时再改。配套示意：[assets/home-discover.svg](assets/home-discover.svg)。侧栏各目录的定义与优先级见 [§10](#10-侧栏信息架构与功能规划)。

### 11.1 范围与现状

| 项 | 现状（`ui/src/App.vue`） | 本节目标 |
| --- | --- | --- |
| 上块 Brokers & platforms | `section[aria-labelledby="h-brokers"]`；数据 `brokers: Broker[]`（8 条：TradingView、Hyperliquid、Polymarket、Interactive Brokers、MetaTrader 5、Alpaca、OKX、Kalshi）；副标题 “Official servers and everything the community built for each one”；右上 “All brokers →” 指向 `#` | 8 张期货柜台 / 仿真 / 交易所 / 参考实现卡；中文副标题；链接到 Brokers 目录 |
| 下块 Start here | `section[aria-labelledby="h-start"]`；`tabs`（MCP servers、Skills、Agents、Commands、Hooks、Settings、Plugins）、`startCards`、`activeTab` 默认 `"MCP servers"`；副标题 “Our own components and official servers first, then the most-starred community picks”；底部 `allLinkLabel` 写死 “All 102 mcp servers →” 等参考站数字 | Tab 按 §10 优先级启用 / 标规划中 / 隐藏；每个启用 Tab 4–6 张 mystabx 精选卡；计数由数据算出 |
| 类型 | `type Broker = { name; meta; letter; color; light? }`；`type ResourceCard = { name; desc; official?; trades: "read" \| "live" \| "paper"; stars: string }` | 扩展为结构化字段（见 §11.2.3、§11.3.5），保留现有字段以减少模板改动 |
| 路由 | `ui/package.json` 只有 `vue`，**没有 vue-router**；所有卡片 `href="#"` | v1 用 hash 形式的约定 path（见 §11.4.2） |

页面顺序（不变）：顶栏 → Hero → **Brokers & platforms** → **Start here** → 推广区（The Mystabx Playbook，见 §10.7）→ 页脚。

### 11.2 A. Brokers & platforms

#### 11.2.1 区块目的与文案定稿

- **目的**：按「柜台 / 仿真环境 / 交易所 / 参考实现」给读者一个入口。点一张卡，进入该对象的 CTP 接入说明、差异说明与关联的 Skills / Commands / Settings / Libraries。
- **标题（保留英文，与侧栏 Brokers 一致）**：`Brokers & platforms`
- **副标题定稿**：
  - 中文：**期货公司、仿真柜台与交易所的 CTP 接入知识，以及本仓库参考实现**
  - 英文（如需双语）：CTP access guides for futures brokers, simulation environments and exchanges, plus the mystabx reference stack
- **右上链接定稿**：`All brokers →`，目标 `/brokers`（侧栏 Brokers 列表页，见 §11.2.6）。

#### 11.2.2 布局

沿用现有样式，不改 CSS：

| 视口宽度 | `.grid-4` 列数 | 8 张卡的排法 |
| --- | --- | --- |
| > 1499px | 4 列 | 2 行 × 4 张（与截图一致） |
| 1024–1499px | 3 列 | 3 + 3 + 2 |
| 640–1023px | 2 列 | 4 行 × 2 张 |
| ≤ 639px | 1 列 | 8 行 |

- 每张卡（`.broker-card`）：左侧 40×40 字母块（`.logo-tile`，底色 `color`，文字 `letter`；`light: true` 时浅底深字），右侧两行：名称（`b`）+ 一行 meta（灰色、单行省略）。
- 首页**最多展示 8 张**（`homeOrder` 升序取前 8）；多出的条目只出现在 `/brokers` 列表页。
- 排序：第一行柜台 / 仿真 / 参考实现，第二行交易所。

#### 11.2.3 数据模型（TypeScript）

```ts
/** 条目类别：柜台/期货公司、仿真环境、交易所（交易场所）、本仓库参考实现 */
type BrokerKind = "broker" | "simulation" | "exchange" | "reference";

/** 环境：仿真 / 实盘 / 两者都有 / 不适用（交易所、参考实现可用 both 或 na） */
type BrokerEnv = "sim" | "live" | "both" | "na";

/** 内容状态：已有内容 / 占位（规划中） */
type ContentStatus = "published" | "placeholder";

interface BrokerPlatformCard {
  id: string;                 // 稳定 slug，用于路由 /brokers/:id，例如 "hongyuan-sim"
  name: string;               // 卡片名称，例如 "宏源仿真"
  kind: BrokerKind;
  env: BrokerEnv;
  envLabel: string;           // meta 第二段，例如 "仿真 · CTP"、"交易所 · 玉米"
  resourceCount: number;      // 该条目下已发布的关联内容数；0 → 显示「内容整理中」
  letter: string;             // 字母块文字，1–5 个字符，例如 "宏源"、"SN"、"SHFE"
  color: string;              // 字母块底色（十六进制）
  light?: boolean;            // 底色偏浅时置 true，字母改深色
  status: ContentStatus;
  href: string;               // 点击目标，例如 "#/brokers/hongyuan-sim"
  homeOrder?: number;         // 首页排序；未设置则不在首页展示
  relatedIntent?: string;     // 编辑备注：该条目计划关联哪些内容（不渲染）
}
```

- **meta 行由程序拼接**，不要手写整句：
  - `resourceCount > 0` → `"{resourceCount} 个资源 · {envLabel}"`，例如 `4 个资源 · 仿真 · CTP`
  - `resourceCount === 0` → `"内容整理中 · {envLabel}"`
- 现有模板里按色值硬编码判断浅底（`b.color === '#97fce4' || b.color === '#f2c94c'`）应删除，只看 `light` 字段。
- `resourceCount` 口径：该柜台 / 交易所条目详情页「关联条目」中**已发布**的内容数（对接文档、Skills、Commands、Settings 模板、Libraries）。v1 静态填写，后期由数据源统计。

#### 11.2.4 v1 条目清单

共 **9 条**，首页展示前 **8 张**；第 9 条「其它期货公司 CTP」只在 `/brokers` 列表页出现。`resourceCount` 为按当前仓库已有资料给出的建议初始值，发布前按实际内容核对。

| homeOrder | id | name | kind | env | envLabel | resourceCount | letter | color | light | status | 关联资源意图 | 点击目标 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `hongyuan-sim` | 宏源仿真 | simulation | sim | 仿真 · CTP | 4 | 宏源 | `#1f4e79` | — | published | [ctp-hongyuan.md](ctp-hongyuan.md)（仿真 vs 实盘、公开连接字段）、[ctp-md-ws.md](ctp-md-ws.md)、`deploy/config/hongyuan.toml.example`、[third_party/ctp/README.md](../third_party/ctp/README.md)；参考实现当前优先宏源仿真 | `#/brokers/hongyuan-sim` |
| 2 | `simnow` | SimNow | simulation | sim | 仿真 · CTP | 0 | SN | `#0f766e` | — | placeholder | 上期技术 SimNow 仿真环境：账号申请、前置、与宏源仿真的差异（内容待写） | `#/brokers/simnow`（占位详情：「内容整理中」） |
| 3 | `hongyuan-live` | 宏源实盘 | broker | live | 实盘 · CTP | 1 | 宏源 | `#7c2d12` | — | placeholder | [ctp-hongyuan.md](ctp-hongyuan.md) §1 仿真 vs 实盘表；实盘前置以期货公司通知为准，独立 profile；固定显示风险提示 | `#/brokers/hongyuan-live`（占位详情） |
| 4 | `mystabx-reference` | mystabx 参考实现 | reference | both | 开源 · Vue 3 + C++ + CTP | 5 | BX | `#111827` | — | published | 仓库 README、[architecture.md](architecture.md)、`start.sh`、`api/`（`server_api`）、`gateway/`（`mystabx-md-feed`） | `#/brokers/mystabx-reference`，或直接 GitHub 仓库 `https://github.com/mystabx/mystabx`（二选一，v1 建议站内详情） |
| 5 | `shfe` | 上期所 | exchange | na | 交易所 | 0 | SHFE | `#b91c1c` | — | placeholder | 上海期货交易所：品种、合约代码规则、交易时段（内容待写） | `#/brokers/shfe`（占位详情） |
| 6 | `dce` | 大商所 | exchange | na | 交易所 · 玉米 | 1 | DCE | `#c2410c` | — | published | 大连商品交易所；`deploy/config/md.toml.example` 的玉米主力 `c2705`（大商所 DCE） | `#/brokers/dce` |
| 7 | `czce` | 郑商所 | exchange | na | 交易所 | 0 | CZCE | `#a16207` | — | placeholder | 郑州商品交易所：品种、合约代码规则、交易时段（内容待写） | `#/brokers/czce`（占位详情） |
| 8 | `cffex` | 中金所 | exchange | na | 交易所 | 0 | CFFEX | `#4338ca` | — | placeholder | 中国金融期货交易所：股指 / 国债期货品种与交易时段（内容待写） | `#/brokers/cffex`（占位详情） |
| — | `other-futures-brokers` | 其它期货公司 CTP | broker | live | 实盘 · CTP | 0 | CTP | `#475569` | — | placeholder | 其他期货公司实盘 CTP 的通用对接说明；后续可拆成具体期货公司条目 | 仅 `/brokers` 列表页 |

说明：

- **交易所不是期货公司**。放进本区块是因为 CTP 是上期技术（SFIT）的接口，交易所决定品种、合约代码与交易时段，读者搭系统时需要这些知识。交易所卡的 meta 必须带「交易所」字样，避免被当成开户柜台。若产品上不希望并列，可把第二行 4 张交易所卡移出首页，只保留在 `/brokers` 列表页的「交易所」筛选下，首页改为 4–5 张。
- 字母块颜色只为区分，不代表机构品牌色；后续可换成机构标志图片（增加可选字段 `logoUrl`）。
- 「宏源仿真」「宏源实盘」字母块都写「宏源」，靠底色（蓝 / 棕）与 meta 的「仿真 / 实盘」区分。

#### 11.2.5 空态与资源数为 0

| 情况 | 显示 |
| --- | --- |
| 单张卡 `resourceCount === 0` | meta 显示「内容整理中 · {envLabel}」；卡片仍可点击，进入占位详情页（标题 + 「内容整理中，欢迎通过开源仓库贡献」+ 返回 Brokers 列表） |
| 单张卡 `status === "placeholder"` | 同上一行；可选在名称后加小字「规划中」（v1 可不加，靠 meta 表达） |
| 整个 `brokers` 数组为空 | 区块标题保留，网格位置显示一块空态：「柜台与交易所内容整理中」，附 `/brokers` 链接 |
| 不显示 | 「0 个资源」、参考站的 “14 resources” 等英文计数 |

#### 11.2.6 与 §10 Brokers 目录的关系

- 首页本区块 = §10.3「Brokers — 期货公司 / 仿真 / 实盘 CTP 接入知识」目录的**精选入口**，不是另一套数据。
- `All brokers →` 与侧栏 `Brokers` 指向同一个列表页 `/brokers`；列表页可按 仿真 / 实盘 / 交易所 / 参考实现 筛选（§10.3 Brokers 列表页）。
- 卡片点击进入 `/brokers/:id` 详情页，详情页结构按 §10.3 Brokers：概述、连接信息（公开字段）、接入步骤、差异说明、参考实现示例、排错、关联条目。
- 侧栏 Brokers 计数 = `/brokers` 列表页条目总数（含首页未展示的条目），与本区块卡片数不必相等。

### 11.3 B. Start here

#### 11.3.1 区块目的与文案定稿

- **目的**：按侧栏 BROWSE 的目录分类，给出每个分类里「先看这些」的精选内容，帮读者从本仓库参考实现与官方文档开始动手。
- **标题（保留英文）**：`Start here`
- **副标题定稿**：
  - 中文：**按目录精选期货量化系统搭建的入门内容：先看本仓库参考实现与官方文档，再看社区补充**
  - 英文（如需双语）：Curated starting points for building a futures quant system, directory by directory

#### 11.3.2 Tab 列表与 v1 状态

| 顺序 | Tab | 对应侧栏目录（§10.4 优先级） | v1 状态 | 说明 |
| --- | --- | --- | --- | --- |
| 1 | Skills | Skills（**v1 必做**） | **启用 · 默认选中** | 6 张精选 |
| 2 | Brokers | Brokers（**v1 必做**） | **启用**（新增，当前 `tabs` 中没有） | 5 张精选 |
| 3 | Commands | Commands（v1 可先做壳） | **启用** | 6 张，均来自现有 `start.sh` / 构建 / 行情端点 |
| 4 | Settings | Settings（v1 可先做壳） | **启用** | 4 张配置指南 |
| 5 | Libraries | Libraries（v1 可先做壳） | **启用**（新增） | 4 张参考实现模块 |
| 6 | MCP servers | MCP servers（v1 可先做壳） | **显示，标「规划中」** | 可点击；内容区显示规划中空态，不放任何参考站条目 |
| — | Agents | Agents（后期） | **隐藏** | 有内容后再显示为「规划中」 |
| — | Hooks | Hooks（后期） | **隐藏** | 同上 |
| — | Plugins | Plugins（后期） | **隐藏** | 同上 |

- 默认 Tab 从当前的 `"MCP servers"` 改为 `"Skills"`。
- 「规划中」Tab：文字后加小字「· 规划中」，样式用弱化色；仍可点击，用于告知读者该目录存在。
- Tab 顺序按优先级：v1 必做 → 壳 → 规划中。

#### 11.3.3 各启用 Tab 的精选卡片

徽章字段含义见 §11.3.6：「本站」= 本仓库文档 / 参考实现；环境徽章 只读 / 仿真优先 / 涉及实盘。右下角为可选「推荐」标记（替代参考站的 GitHub 星标）。

##### Skills（6 张）

| id | name | desc | 来源徽章 | 环境徽章 | 推荐 | 点击目标 |
| --- | --- | --- | --- | --- | --- | --- |
| `connect-ctp-md` | 接 CTP 行情 | 登录行情前置、订阅合约，经 `mystabx-md-feed` 与 `server_api` 把 tick 推到浏览器，看到玉米主力实时行情 | 本站 | 只读 | ✓ | `#/skills/connect-ctp-md` |
| `local-start` | 本地启动参考实现 | 用 `./start.sh` 检查依赖，按 api → ui 拉起本机最小栈，以及停止与排查 | 本站 | 只读 | ✓ | `#/skills/local-start` |
| `md-websocket` | 行情 WebSocket 接入 | `/ws/md` 消息信封、断线重连、mock / CTP 来源区分与环境标识 | 本站 | 只读 | — | `#/skills/md-websocket` |
| `risk-checklist` | 风控检查清单 | 盘前 Guardian：限价带、手数、资金、交易时段与重复单（教程形式；`risk/` 目前为目录骨架） | 本站 | 只读 | — | `#/skills/risk-checklist` |
| `sim-trading-loop` | 仿真交易闭环 | 报单 → 风控检查 → 柜台回报 → 委托 / 成交 / 持仓核对，只在仿真环境讲解（规划中） | 本站 | 仿真优先 | — | `#/skills/sim-trading-loop` |
| `backtest-steps` | 回测步骤 | 历史数据准备、撮合假设与绩效指标解读（`engine/` 目前为目录骨架） | 本站 | 只读 | — | `#/skills/backtest-steps` |

##### Brokers（5 张）

| id | name | desc | 来源徽章 | 环境徽章 | 推荐 | 点击目标 |
| --- | --- | --- | --- | --- | --- | --- |
| `hongyuan-sim-setup` | 宏源仿真对接 | 宏源仿真的 BrokerID、行情 / 交易前置与配置模板；参考实现当前优先这条链路 | 本站 | 仿真优先 | ✓ | `#/brokers/hongyuan-sim` |
| `simnow-setup` | SimNow 接入 | 上期技术 SimNow 仿真环境的账号申请与 CTP 接入要点（内容整理中） | — | 仿真优先 | — | `#/brokers/simnow` |
| `sim-vs-live` | 仿真与实盘差异 | 前置地址、凭证、配置文件与界面环境标识如何隔离，仿真前置不等于实盘 | 本站 | 只读 | ✓ | `#/brokers/sim-vs-live` |
| `hongyuan-live-setup` | 宏源实盘 CTP | 实盘前置以期货公司最新通知为准，与仿真使用独立 profile；附风险提示 | 本站 | 涉及实盘 | — | `#/brokers/hongyuan-live` |
| `ctp-sdk-build` | CTP SDK 放置与构建 | 上期技术官方 CTP SDK 的目录约定，以及 `MYSTABX_WITH_CTP` 构建开关 | 本站 | 只读 | — | `#/libraries/ctp-sdk` |

##### Commands（6 张）

| id | name | desc | 来源徽章 | 环境徽章 | 推荐 | 点击目标 |
| --- | --- | --- | --- | --- | --- | --- |
| `start` | `./start.sh` | 按 api → ui 拉起本机最小栈；端口被本项目占用时先清理再重启 | 本站 | 只读 | ✓ | `#/commands/start` |
| `check` | `./start.sh check` | 检查依赖与就绪状态（C++ 二进制、Drogon、Node 等） | 本站 | 只读 | — | `#/commands/check` |
| `stop` | `./start.sh stop` | 停止本项目的 api / ui 进程，不误杀无关进程 | 本站 | 只读 | — | `#/commands/stop` |
| `build-cpp` | 构建 C++ 服务 | CMake 编译 `server_api`；开启 `-DMYSTABX_WITH_CTP=ON` 时可生成 `mystabx-md-feed` | 本站 | 只读 | — | `#/commands/build-cpp` |
| `ws-subscribe` | 订阅玉米主力行情 | 连接 `ws://127.0.0.1:8080/ws/md?inst=c2705`，查看 tick 推送 | 本站 | 只读 | — | `#/commands/ws-subscribe` |
| `health` | 健康检查 | `GET /api/health`，确认服务、行情模式（mock / ctp）与环境标识 | 本站 | 只读 | — | `#/commands/health` |

##### Settings（4 张）

| id | name | desc | 来源徽章 | 环境徽章 | 推荐 | 点击目标 |
| --- | --- | --- | --- | --- | --- | --- |
| `hongyuan-profile` | 宏源仿真配置模板 | `deploy/config/hongyuan.toml.example` 与本机 `hongyuan.local.toml`；凭证用环境变量或本地文件，不入库 | 本站 | 仿真优先 | ✓ | `#/settings/hongyuan-profile` |
| `env-isolation` | 仿真 / 实盘环境隔离 | `env_mode = "sim" / "live"`，界面常驻环境徽章；两种环境分文件、分前置 | 本站 | 只读 | — | `#/settings/env-isolation` |
| `md-source` | mock / CTP 行情源切换 | 缺少 SDK、凭证或 md-feed 时回退 mock；`source=ctp` 时若 `env_mode=sim` 仍是仿真 | 本站 | 只读 | — | `#/settings/md-source` |
| `ports-and-instrument` | 端口与默认合约 | API 8080、UI 5173 与开发代理；默认订阅玉米主力 `c2705`（可改） | 本站 | 只读 | — | `#/settings/ports-and-instrument` |

##### Libraries（4 张）

| id | name | desc | 来源徽章 | 环境徽章 | 推荐 | 点击目标 |
| --- | --- | --- | --- | --- | --- | --- |
| `server-api` | `server_api` | C++ Drogon 服务：REST + `/ws/md`，不链接 Thost；无二进制时回退 Python 桥 | 本站 | 只读 | ✓ | `#/libraries/server-api` |
| `md-feed` | `mystabx-md-feed` | CTP 行情子进程：连接行情前置、订阅合约，经 JSONL 管道交给 `server_api` | 本站 | 只读 | — | `#/libraries/md-feed` |
| `vue-ui` | Vue 研究界面 | `ui/`：Vue 3 首页、顶栏行情芯片与环境徽章 | 本站 | 只读 | — | `#/libraries/vue-ui` |
| `config-templates` | 配置模板 | `deploy/config/*.toml.example`：宏源仿真连接占位与行情订阅默认值 | 本站 | 只读 | — | `#/libraries/config-templates` |

##### MCP servers（规划中，0 张）

不放卡片。内容区显示规划中空态（见 §11.3.4）。后续可收录的示例（来自 §10.3 MCP servers）：「CTP 行情只读 MCP：把 `server_api` 的 `/ws/md` / REST 行情包装成 MCP 工具」。

#### 11.3.4 Tab 切换行为与底部链接规则

**Tab 切换**

- 点击 Tab 或键盘（Tab 聚焦后 ← / → 切换，可选）更新 `activeTab`；下方网格替换为该 Tab 的卡片；底部链接文字与目标同步更新。
- v1 切换 Tab **不改变 URL**；后期可选 `?tab=skills` 或 `#/?tab=skills` 以便分享。
- 无障碍：保留现有 `role="tablist"` / `role="tab"` / `aria-selected`。
- 规划中 Tab 被选中时，网格位置显示一块空态卡：「MCP servers 目录规划中：后续收录可接入期货量化研究流程的只读行情 / 数据服务。」底部链接为「查看 MCP servers 目录 →」。

**底部「All N xxx →」**

| 情况 | 文案 | 目标 |
| --- | --- | --- |
| 启用 Tab，目录条目总数 N > 0 | `All {N} {tab 小写} →`，例如 `All 6 skills →`、`All 5 brokers →` | 该目录列表页，例如 `#/skills` |
| 启用 Tab，N = 0 | `查看 {Tab} 目录 →` | 该目录列表页（壳） |
| 规划中 Tab | `查看 {Tab} 目录 →` | 该目录占位页 |

- **N 由数据计算**，不再写死参考站数字（102、59、55、8、6、4、7）：

```ts
const directoryTotals: Record<StartTabId, number> = { /* 各目录已发布条目总数 */ };
// N = directoryTotals[activeTab] ?? startCards[activeTab].length
```

- N 是**目录条目总数**，可以大于首页精选卡片数；与侧栏同名目录的计数同源。

#### 11.3.5 数据模型与 `startCards` 结构

```ts
type StartTabId =
  | "skills" | "brokers" | "commands" | "settings" | "libraries"
  | "mcp-servers" | "collections" | "agents" | "hooks" | "plugins";

type TabVisibility = "enabled" | "planned" | "hidden";

interface StartTab {
  id: StartTabId;
  label: string;            // 显示名，与侧栏一致，例如 "Skills"
  visibility: TabVisibility;
  directoryHref: string;    // 底部链接与目录列表页，例如 "#/skills"
}

/** 来源：本站（本仓库文档 / 参考实现）/ 官方（外部机构官方）/ 社区 */
type SourceKind = "site" | "official" | "community";

/** 内容性质（不是权限）：只读资料 / 只在仿真环境讲解或操作 / 涉及实盘 */
type ContentEnv = "read" | "paper" | "live";

interface StartCard {
  id: string;               // slug，用于详情路由
  name: string;
  desc: string;             // 1–2 句中文，超出两行省略（现有 .card-desc 两行截断）
  source?: SourceKind;      // 替代旧字段 official?: boolean
  env: ContentEnv;          // 替代旧字段 trades
  recommended?: boolean;    // 右下角「推荐」标记，替代旧字段 stars
  status: ContentStatus;    // published | placeholder（placeholder 可在名称后加「规划中」）
  href: string;             // 例如 "#/skills/connect-ctp-md"
}

const startTabs: StartTab[] = [
  { id: "skills",      label: "Skills",      visibility: "enabled", directoryHref: "#/skills" },
  { id: "brokers",     label: "Brokers",     visibility: "enabled", directoryHref: "#/brokers" },
  { id: "commands",    label: "Commands",    visibility: "enabled", directoryHref: "#/commands" },
  { id: "settings",    label: "Settings",    visibility: "enabled", directoryHref: "#/settings" },
  { id: "libraries",   label: "Libraries",   visibility: "enabled", directoryHref: "#/libraries" },
  { id: "mcp-servers", label: "MCP servers", visibility: "planned", directoryHref: "#/mcp-servers" },
  { id: "agents",      label: "Agents",      visibility: "hidden",  directoryHref: "#/agents" },
  { id: "hooks",       label: "Hooks",       visibility: "hidden",  directoryHref: "#/hooks" },
  { id: "plugins",     label: "Plugins",     visibility: "hidden",  directoryHref: "#/plugins" },
];

const startCards: Partial<Record<StartTabId, StartCard[]>> = {
  skills: [/* §11.3.3 Skills 6 张 */],
  brokers: [/* 5 张 */],
  commands: [/* 6 张 */],
  settings: [/* 4 张 */],
  libraries: [/* 4 张 */],
  "mcp-servers": [],
};

const defaultTab: StartTabId = "skills";
```

- 渲染的 Tab = `startTabs.filter(t => t.visibility !== "hidden")`。
- 兼容：若短期不想改模板，可保留 `official` / `trades` / `stars` 字段名，只改显示文案（`official` → 「本站」，`trades` → 中文环境徽章，`stars` 不渲染）；新字段名为推荐方案。

#### 11.3.6 徽章语义（不是权限）

| 字段 | 值 | 徽章文案 | 样式（现有类） | 含义 |
| --- | --- | --- | --- | --- |
| `source` | `site` | 本站 | `pill-official` | 来自 mystabx 本仓库的文档或参考实现 |
| `source` | `official` | 官方 | `pill-official` | 外部机构官方发布（如期货公司、上期技术） |
| `source` | `community` | 社区 | `pill-read` | 社区贡献 |
| `source` | 未设置 | 不显示 | — | — |
| `env` | `read` | 只读 | `pill-read` | 阅读 / 学习类内容，不涉及下单 |
| `env` | `paper` | 仿真优先 | `pill-read` | 内容只在仿真环境讲解或操作 |
| `env` | `live` | 涉及实盘 | `pill-live`（警示色） | 内容涉及实盘对接；详情页固定显示风险提示 |
| `recommended` | `true` | 推荐 | 新增小徽章（浅黄底） | 编辑推荐的入门内容 |

- 参考站的 GitHub 星标数字（“2.3k” 等）和 “—” **全部去掉**：mystabx 没有对应的社区星标数据。
- 这些徽章只描述内容性质与来源，**不代表用户权限**；v1 不做 RBAC 或账号体系（与 §5、§10.7 一致）。
- 环境徽章与顶栏环境芯片口径一致：**仿真 ≠ 实盘**；`source=ctp` 不等于实盘。

#### 11.3.7 与侧栏 BROWSE 各目录的关系

| Start here Tab | 侧栏目录 | 关系 |
| --- | --- | --- |
| Skills | BROWSE › Skills | 精选 6 张 ⊂ Skills 列表页；底部链接 → `/skills` |
| Brokers | BROWSE › Brokers | 精选 5 张；与上块 Brokers & platforms 共用 Brokers 条目数据（同一 `id` 指向同一详情页） |
| Commands | BROWSE › Commands | 精选命令；底部链接 → `/commands` |
| Settings | BROWSE › Settings | 精选配置指南；底部链接 → `/settings` |
| Libraries | BROWSE › Libraries | 精选参考实现模块；底部链接 → `/libraries` |
| MCP servers（规划中） | BROWSE › MCP servers | 空态 → `/mcp-servers` 壳页面 |

Start here 不新增目录，只是首页上的「按目录精选」视图；条目 `id` 与各目录详情页共用。

### 11.4 C. 实现约束

#### 11.4.1 数据来源

- v1 允许静态数据：建议抽到 **`ui/src/data/home-discover.ts`**（导出 `brokerPlatforms`、`startTabs`、`startCards`、`directoryTotals`、类型定义），`App.vue` 只负责引入与渲染；若改动要尽量小，也可以暂时留在 `App.vue`。
- 后期可改为 JSON（如 `ui/public/data/home-discover.json`）或 CMS / 仓库内 Markdown 前置元数据；字段名保持本节定义，前端不必改模板。
- 不在前端写死计数；meta、底部 All N、侧栏计数都从数据计算。

#### 11.4.2 路由约定

当前 `ui/` 没有 vue-router。v1 链接使用 **hash 形式的约定 path**，将来引入路由时可直接改成 history 模式的同名 path：

| 页面 | 约定 path（hash 形式） | 说明 |
| --- | --- | --- |
| 首页 | `#/` | — |
| 目录列表页 | `#/brokers`、`#/skills`、`#/commands`、`#/settings`、`#/libraries`、`#/mcp-servers` | `All brokers →`、底部 `All N xxx →`、侧栏同名项 |
| 条目详情页 | `#/brokers/:id`、`#/skills/:id`、`#/commands/:id`、`#/settings/:id`、`#/libraries/:id` | 卡片点击 |
| 占位详情页 | 同详情页 path | `status === "placeholder"` 的条目显示「内容整理中」 |

- v1 若尚未做列表 / 详情页，链接仍写约定 path；点击后页面不变或显示占位，**不要**链接到参考站或外部无关站点。
- 外部链接只允许 mystabx 自己的仓库（如 `https://github.com/mystabx/mystabx`）。

#### 11.4.3 其他约束

- 不实现完整 RBAC、登录或收藏；徽章语义见 §11.3.6。
- 文案中文为主；标题「Brokers & platforms」「Start here」与 Tab 名保留英文（与侧栏菜单名一致）。
- 不出现参考站的加密 / 美股 / 预测市场条目与英文说明（TradingView、Hyperliquid、Polymarket、Interactive Brokers、MetaTrader 5、Alpaca、OKX、Kalshi、Zerodha、NYSE 等）。
- 涉及实盘的卡片与详情页遵守 §10.8 风险提示：「仅供学习，不构成投资建议；实盘前请先在仿真环境验证」。
- 本规格只覆盖这两块；hero、推广区（The Claude Quant Playbook → The Mystabx Playbook）、右侧栏 Setup guides / Papers 仍是参考站内容，另行处理（§10.7）。

### 11.5 验收标准

**Brokers & platforms**

- [ ] 标题 `Brokers & platforms`；副标题为「期货公司、仿真柜台与交易所的 CTP 接入知识，以及本仓库参考实现」。
- [ ] 网格 8 张卡：宏源仿真、SimNow、宏源实盘、mystabx 参考实现、上期所、大商所、郑商所、中金所（宽屏 2 行 × 4 列）。
- [ ] 没有任何参考站条目（TradingView、Hyperliquid、Polymarket、Interactive Brokers、MetaTrader 5、Alpaca、OKX、Kalshi）。
- [ ] meta 行格式为「N 个资源 · envLabel」；`resourceCount === 0` 时显示「内容整理中 · envLabel」，不显示「0 个资源」。
- [ ] 字母块浅底只由 `light` 字段控制，无按色值硬编码判断。
- [ ] `All brokers →` 指向 `#/brokers`；每张卡指向 `#/brokers/:id`。

**Start here**

- [ ] 标题 `Start here`；副标题为「按目录精选期货量化系统搭建的入门内容：先看本仓库参考实现与官方文档，再看社区补充」。
- [ ] Tab 依次为 Skills、Brokers、Commands、Settings、Libraries、MCP servers（· 规划中）；Agents、Hooks、Plugins 不显示。
- [ ] 默认选中 Skills。
- [ ] 点击各 Tab 能切换卡片：Skills 6、Brokers 5、Commands 6、Settings 4、Libraries 4；MCP servers 显示规划中空态。
- [ ] 卡片说明为中文；徽章为「本站」+ 只读 / 仿真优先 / 涉及实盘；右下角无 GitHub 星标数字，推荐卡片显示「推荐」。
- [ ] 底部链接随 Tab 变化，N 来自数据；目标为对应目录 `#/skills` 等；无参考站数字（102、59、55…）。
- [ ] 卡片点击目标为 `#/{目录}/:id`。

**通用**

- [ ] 浅色 / 深色主题下字母块与徽章可读。
- [ ] `npm run build`（含 `vue-tsc`）通过。

### 11.6 建议实现顺序

1. **Brokers 数据与文案**：替换 `brokers` 数组为 §11.2.4 的 8 张；改副标题；`All brokers →` 改为 `#/brokers`；meta 改为计算函数；删除浅底色值硬编码。
2. **Start here 数据与 Tab**：替换 `tabs` 为 `startTabs`（含 visibility）；默认 Tab 改 Skills；替换 `startCards` 为 §11.3.3 的内容；徽章改中文；去掉星标，加「推荐」。
3. **底部链接**：`allLinkLabel` 改为按数据计算 N 与目录名。
4. **抽数据文件**：移到 `ui/src/data/home-discover.ts`（可与第 1 步同时做）。
5. **接路由**：列表 / 详情页就绪后，把 hash 约定 path 接到真实页面（可引入 vue-router）。

### 11.7 变更说明

- **v0.6.21**：新增 §11 首页发现区开发规格（Brokers & platforms / Start here）：文案定稿、布局、TypeScript 数据模型、v1 条目清单（Brokers 9 条、首页 8 张；Start here 启用 5 个 Tab 共 25 张精选卡 + 1 个规划中 Tab）、空态、徽章语义、路由约定、验收标准与实现顺序；新增 [assets/home-discover.svg](assets/home-discover.svg)。仅文档，未改 `ui/` 代码。
- **v0.6.22**：去掉首页页脚上方细横线（`.foot`）与侧栏用户区上方细横线（`.side-foot`）；在用户 pill 上方预留升级/指南推广位（`.side-promo` 占位）。
- **v0.6.23**：侧栏 Browse / Resources 图标改为统一简约 stroke SVG（`ui/src/SideNavIcon.vue`：Home、MCP servers、Skills、Agents、Commands、Hooks、Settings、Plugins、Libraries、Brokers、Collections、Learn、Community、The Playbook）。
