# 变更明细（按 z）

产品版本格式见 [versioning.md](versioning.md)。本文件记录 **每一次 `x.y.z` 的 z 级**功能与文档变化。README「版本记录」只保留 x/y 总结。

当前版本：**v0.6.62**（2026-12-09，Asia/Shanghai）

---

## v0.6.62 — 2026-12-09

- 门户文档目录卡与文章页标题上方标注开放范围（`全部用户` / `Lite` / `Pro` / `Ultra`）；md frontmatter `access:` + `docs-catalog-meta` 回退；`tools/gen_docs_catalog.py` 重建 generated。搭建指南按重要程度初分档。操作手册 §6.1。

## v0.6.61 — 2026-12-09

- 数据层增加历史行情读取方案：Hive Parquet（`data/history`）分区裁剪优先，SQLite/`ticks` CSV 回退；指南 [guides/history-data-read.md](guides/history-data-read.md)；架构 §2.4 与分层示意图同步。
- `GET /api/md/history` 实现 Parquet 直读基础（`api/md/parquet_history.py` + `history.py`）；Vite 中间件经 `md.history_cli` 共用；FE 契约不变。C++ `server_api` 同路由仍延期。

## v0.6.60 — 2026-12-09

- 门户与后台壳层增加轻量动效：路由淡入淡出、侧栏激活指示与悬停、按钮 / 链接过渡、登录 / 会员 / 用户菜单开合；尊重 `prefers-reduced-motion`；行情 tick 表不做额外动画。操作手册新增 §7 说明。

## v0.6.59 — 2026-12-09

- 按 `docs/guides/lightweight-charts.md` 接入 TradingView **lightweight-charts@5.3.0**：行情 `QuoteBoard` 与自选双图用 `KlineChart` / `IntradayChart` 替换 SVG `PriceChart` / `IntradayAreaChart` / `MacdPane`；涨红跌绿、成交量 + MACD pane；移除 `seedBars` 合成 K 线。
- 新增 `GET /api/md/history`（Vite 中间件读 `data/history_db` + `data/ticks`；Python 桥同步实现）；前端 `fetchMdHistory` + AbortController。

## v0.6.58 — 2026-12-09

- 根 README 嵌入关键架构图：`architecture-overview.svg`、`marketdata-delivery.svg`、`marketdata-flow.svg`；并新增「界面预览」截图（后台壳层 / 行情三区 / 主力列表）。
- `docs/architecture.md` 文首补嵌分层总览图；截图入库 `docs/assets/screenshots/`。

## v0.6.57 — 2026-12-09

- 产品设计新增后台模块详细规格 **§12.7–§12.14**（对标 §12.6 粒度）：交易台、组合、资讯、回测、策略、分析、设置、个人资料（定位/边界、路由、布局、功能清单、状态、旅程、接口对照、组件拆分、验收）。
- §12.3 表格：上述模块由「可先做壳」改为「详见 §12.x」；行情仍引用已实现 §12.6。
- 规划要点：仿真优先与环境标识；浏览器不做风控终判；交易台复用 `QuoteBoard`/`DepthPanel` 并与行情 `?inst=` 互通；资讯/策略 v1 可用 stub；回测独立进程；策略不做云端无人值守实盘承诺；设置凭证仅脱敏摘要；个人资料复用 UserMenu/`MembershipModal`。

## v0.6.56 — 2026-12-08

- 合并双端分叉：保留 GitHub 侧后台主区铺满、门户↔后台标签复用（`shellTabs`），并以 §12.6 **真实 `/ws/md` 行情页**（`MarketsPage` + `useMdSocket`）替换演示静态报价板。
- 后台行情 v1：三区布局（自选 / 主报价 / 盘口+Tick）+ 连接状态条；自选 localStorage；合约 stub 与交易所分组；URL `?inst=`；「去交易台」带合约；工作台快捷入口。涨跌额 / 分时 K 线 / 五档仍为占位。

## v0.6.55 — 2026-12-08

- （Gitee 线）按 product-design §12.6 实现后台行情页 `/ws/md` 通路；随后与 GitHub 线在 v0.6.56 合并。

## v0.6.54 — 2026-12-08

- 产品设计新增 §12.6 后台「行情」规格（三区布局、功能清单、用户旅程、接口对照、验收）。
- （GitHub 线曾落地静态多面板演示板，已由 v0.6.56 真实行情页替代。）

## v0.6.53 — 2026-12-08

- 门户 markdown 表格首列中文不再竖排。
- 门户 ↔ 后台切换**复用标签**：`BroadcastChannel` + 命名窗口（`mystabx-portal` / `mystabx-backend`）。

## v0.6.52 — 2026-12-08

- 游客从顶栏「量化平台演示」登录成功后打开/聚焦后台；侧栏普通登录仍留在门户；直达后台路由登录后本页进入目标 hash（`AuthContinue`）。
- **后台主内容区铺满**：去掉门户 1480/720 窄栏；后台隐藏门户页脚。
- 头像兜底：中文末两字忽略标点。

## v0.6.51 — 2026-12-08

- 会员标价重排：连续包月 < 包月；年费总价低于包月×12（折算月均更低）。Pro 连续 ¥59 / 包月 ¥69 / 年费 ¥468；Ultra 连续 ¥149 / 包月 ¥169 / 年费 ¥1908；`priceFor` 区分 `continuousMonthly`。
- `MembershipModal` 年费角标按 Pro 相对包月×12 动态显示节省比例；续费提示行固定高度（v0.6.50）一并保留。

## v0.6.50 — 2026-12-08

- `MembershipModal` 续费提示行固定高度：始终渲染占位（空时 `visibility: hidden` + `min-height`），切换「连续包月」不再抖动布局。

## v0.6.49 — 2026-12-08

- 门户 docs 分类卡片加大：两列大卡、摘要约 5 行、底部收藏数（星标 stub）。

## v0.6.48 — 2026-12-08

- 门户 docs **分类页**改版：标题 + 计数、中文摘要、搜索/排序工具行、卡片网格（沿用首页 `.card` / `.grid-4`），不再用简单列表；参考 Libraries 分类头样式。

## v0.6.47 — 2026-12-08

- **后台固定侧栏 IA**：`product-design.md` 新增 **§12**（工作台 + 交易 / 研究 / 系统）；`backendNavGroups` 分组渲染；模块页改用 `BackendStubPage`（标明后台、非 docs 驱动）。
- 门户仍走 `docs/<slug>/` 浏览；后台路由仅 `#/backend/*`，与 docs 目录解耦。
- 去掉误用于后台的「知识目录」占位页。

## v0.6.46 — 2026-12-08

- 后台顶栏按钮文案改为 **「返回门户」**。
- 会员档位徽章改为用户名右上角**角标/上标**样式（侧栏 pill + UserMenu）。

## v0.6.45 — 2026-12-08

- UserMenu：签到改为抬头右侧**文字按钮**（非实心卡片）；Lite/Pro/Ultra 徽章分色（灰 / 蓝 / 金）；档位为 Ultra 时隐藏「升级权益」横幅。

## v0.6.44 — 2026-12-08

- 侧栏用户 pill / UserMenu 用户名旁增加会员档位徽章（Lite / Pro / Ultra）；`useMembership` 暴露 `currentTierId` / `currentTierName` 并在升级弹层关闭与菜单打开时刷新。
- 确认头像规则已落地：英文取首词首字母；中文取末两字 Han（`userAvatarLabel`）。

## v0.6.43 — 2026-12-08

- 主题「跟随系统」加固：`prefers-color-scheme` 解析 + 单一 `change` 监听（legacy `addListener` 回退）；选中时立即同步 OS；`html` 同步 `color-scheme`。

## v0.6.42 — 2026-12-08

- **知识平台（门户）docs 浏览**：侧栏 Browse/Learn 每项 ↔ `docs/<slug>/`；`GET /api/docs`、`/api/docs/{slug}`、`/api/docs/{slug}/{name}`（C++ `server_api` + Python 桥）；前端列表 + markdown 渲染；侧栏计数 = 目录内 `.md` 文件数。
- 文档归集：CTP 文迁入 `docs/brokers/`、`docs/marketdata/`；各 slug 种子页；约定见 `docs/README.md`。
- **命名**：知识平台 = 门户；量化平台演示 = 后台。顶栏「量化平台演示」登录后**新标签**打开后台；同壳层，侧栏菜单不同。

## v0.6.41 — 2026-12-08

- 仓库许可由 MIT No Attribution 改为 **GNU AGPL-3.0**：根目录 `LICENSE` 换为完整 AGPL-3.0 正文；README / 产品设计 / 架构文档补充许可说明；页脚链改为 AGPL-3.0；`ui/package.json` 增加 `license: AGPL-3.0-only`。

## v0.6.40 — 2026-12-08

- 去掉顶栏右侧用户芯片；用户入口仅侧栏 pill → `UserMenu`。
- `UserMenu` 主题项展开子菜单：暗色 / 亮色 / 跟随系统（勾选），接入 `useTheme`（含 `system` 偏好与系统色跟随）。

## v0.6.39 — 2026-12-08

- `UserMenu` 右上角增加关闭（X）按钮。

## v0.6.38 — 2026-12-08

- 顶栏主题/GitHub 旁新增 **「量化平台演示」**：游客点击打开 Auth 弹层；已登录跳转 `#/backend/home` stub 后台首页（`requiresAuth` 路由守卫）。

## v0.6.37 — 2026-12-08

- 点击用户卡改为打开 **UserMenu** 弹出层（头像/姓名/档位/积分、升级权益 CTA、每日签到、邀请 stub、账户列表、底部退出登录）。
- 「升级权益」再打开 `MembershipModal`；退出登录回到用户菜单底部。

## v0.6.36 — 2026-12-08

- 用户区默认隐藏「退出」；退出曾放在会员弹层抬头（现改到用户菜单）。
- 头像文案：英文取首词首字母；中文取末两字（`userAvatarLabel`）。
- 计费新增 **连续包月** 并默认选中；保留包月 / 年费。
- `MembershipModal` 视觉打磨：更松间距、标题层次、柔和表面与积分胶囊。

## v0.6.35 — 2026-12-08

- 侧栏 Upgrade & guide + 登录/注册推广区仅对**游客**展示；登录后隐藏。
- 已登录：点击侧栏用户 pill / 顶栏用户芯片打开升级与签到弹层（`MembershipModal`）。
- 本地开发：Auth 弹层可从 `.env.development.local`（`VITE_LOCAL_TEST_*`）预填测试邮箱/密码；仅 `import.meta.env.DEV` 生效，不进生产构建。

## v0.6.34 — 2026-12-08

- 弹层遮罩关闭改为 **pointerdown + pointerup 均落在 backdrop** 才关闭（`useBackdropDismiss`）；避免在 Auth / Membership 内选中文字后拖出弹层松开误关。

## v0.6.33 — 2026-12-08

- 侧栏「柜台接入」图标对齐 Brokers 参考：古典三角楣 + 三柱 + 基座细描边（`SideNavIcon` brokers，stroke 1.75）。

## v0.6.32 — 2026-12-08

- 侧栏「柜台接入」图标曾改为插头→网关（随后被 v0.6.33 古典庙宇形取代）。

## v0.6.31 — 2026-12-08

- 顶栏去掉游客「登录 / 注册」按钮；游客鉴权仅走侧栏底部入口（已登录顶栏用户芯片保留）。
- Auth 弹层：微信 / 飞书改为官方 1:1 路径并 **inline SVG**（固定 20×20 方框，避免全局 `img { height:auto }` 拉伸）；`public/brand/oauth/*.svg` 同步。
- Auth 底部 stub 说明改为柔和免责排版（UI 字体、分隔线），去掉刺眼的 `<code>` 路径。

## v0.6.30 — 2026-12-08

- 侧栏 Upgrade / `PaidContentCard` 英文标题改用几何无衬线：新增 `--font-sans`（Inter → Hanken Grotesk）；中文 UI 仍走 `--font-ui`（Hanken）。
- `.paid-title` / `.paid-title-sm`（及同风格 `.promo-band h2` / `.rail-book b`）不再使用 Instrument Serif，避免「Mystabx 权益」等标题衬线突兀。

## v0.6.29 — 2026-12-08

- 建立仓库内 **x.y.z** 版本规范：`docs/versioning.md`（z 0–99 进位；任何代码/文档功能改动升 z；主文档只记 x/y 总结；本文件详记每次 z）。
- 以 **v0.6.28** 为规范引入前的功能基线；本版为规范落地本身。
- README「版本记录」收敛为 x/y 总结表，历史 z 迁入本文件；同步 `ui/package.json` 版本字段与产品设计文头。

## v0.6.28 — 2026-12-08

- 首页 §11 发现区落地 + `PaidContentCard`；`EnvStatusChip` 抽出；注册/忘记密码验证码；去掉顶栏环境芯片（组件保留给 debug/admin）。

## v0.6.27 — 2026-12-08

- 游客登录/注册入口与 Auth 弹层 stub；`useAuth`；签到需登录；侧栏/顶栏防误拖。

## v0.6.26 — 2026-12-08

- `ui/src` 目录分层 + vue-router IA 占位页；侧栏视觉打磨；会员去掉 Pro+，仅 Lite/Pro/Ultra。

## v0.6.25 — 2026-12-08

- `ui/` 侧栏按 §10.1 落地；Upgrade & guide 打开会员升级弹层（档位/周期/签到积分/结算兑折扣·券 stub）；`docs/product-design.md` §10.6–§10.9。

## v0.6.24 — 2026-12-08

- `docs/product-design.md` 侧栏按 mystabx 实际功能重命名（中文显示 + 英文 slug）；新增行情/交易/风控/回测一级项；Skills→搭建指南、MCP→接口约定等；§10.0 旧→新对照；§11 Start here Tab 同步；更新 `sidebar-ia.svg` / `home-discover.svg`（仅文档，未改 `ui/`）。

## v0.6.23 — 2026-12-08

- 侧栏菜单图标统一为简约 stroke SVG 套件（`SideNavIcon.vue`）。

## v0.6.22 — 2026-12-08

- 去掉页脚与侧栏用户区上方细横线；用户 pill 上方预留升级/指南推广位。

## v0.6.21 — 2026-12-08

- `docs/product-design.md` 新增 §11 首页发现区开发规格：Brokers & platforms 与 Start here；实现约束、路由约定、验收标准与实现顺序；新增 `docs/assets/home-discover.svg`（仅文档）。

## v0.6.20 — 2026-12-08

- 顶栏取消下滚隐藏，始终 sticky 常显；离开页顶后仍用半透明毛玻璃。

## v0.6.19 — 2026-12-08

- favicon 改为 BX+红笔触字母标；上滑顶栏半透明毛玻璃；浅色页底极淡浅蓝柔和渐变；去掉 hero 右侧字标面板描边。

## v0.6.18 — 2026-12-08

- 去掉侧栏竖分隔与顶栏双横线；hero 介绍卡再平衡字标区/特征格/免责声明；文案「中国期货」改为「国内期货市场」。

## v0.6.17 — 2026-12-08

- Hero 文案改为知识库定位原文 + 风险声明；右侧仅保留单一字标。

## v0.6.16 — 2026-12-08

- Hero 左右分栏 + 中文专业文案；视觉改为品牌字标/字母标（替换蓝底 M）；favicon/页脚同步。
- （同日另条历史记录）`docs/product-design.md` §10 深化每个侧栏菜单项的功能规划；§10.4 汇总表；新增 §10.7 侧栏底部推广位、§10.8 公共页面要素；同步 `docs/assets/sidebar-ia.svg`。

## v0.6.15 — 2026-12-08

- Hero 换 `brand/appicon`、favicon 同源；环境芯片按 hongyuan `env_mode`/`trading_env`（宏源仿真 ⇒ 仿真，不再因 `source=ctp` 标实盘）。

## v0.6.14 — 2026-12-08

- 首页 hero 改为期货量化参考栈产品定位（CTP gateway / `server_api` / Vue research UI）；统计去掉 marketplace 占位数字。

## v0.6.13 — 2026-12-08

- 顶栏主题按钮对齐；页脚精简为署名+GitHub/License；侧栏底用户信息占位；环境芯片按 CTP md 显示实盘/SIM，health/WS `env` 同步。

## v0.6.12 — 2026-12-08

- 产品重新定位为「面向所有人的期货量化系统搭建知识平台」，本仓库为开源参考实现；`docs/product-design.md` §1–§8 与 §10 按知识目录重写；更新 `sidebar-ia.svg` 与 README 简介。

## v0.6.11 — 2026-12-08

- `docs/product-design.md` 新增 §10 侧栏信息架构与功能规划；新增 `docs/assets/sidebar-ia.svg`。

## v0.6.10 — 2026-12-08

- 首页页脚还原；顶栏环境芯片/主题切换/GitHub 浅色胶囊；MYSTABX 像素标题与 wordmark 品牌。

## v0.6.9 — 2026-12-08

- Vue 首页克隆 quant.land / quants.md 布局；WS 玉米主力报价收为顶栏次要芯片。

## v0.6.8 — 2026-12-08

- 新增 CTP 行情 WebSocket 数据交付架构图与 tick 流转流程图（按当前代码），写入 `docs/architecture.md` §4.1。

## v0.6.7 — 2026-12-08

- `start.sh`：端口已被本栈占用时先 `stop`（`.run/pids` + 可识别监听）再重启，不误杀无关进程。

## v0.6.6 — 2026-12-08

- C++ `server_api`（Drogon）REST+WS；首页改 `/ws/md`；CTP 仅 md-feed 管道，不进 server_api。

## v0.6.5 — 2026-12-08

- 首页玉米主力 CTP 行情 SSE 卡片；`/api/md/sse` + mock/CTP Md 桥；`mystabx-md-feed`。

## v0.6.4 — 2026-12-08

- 最小可跑本地栈：Python `/api/health` 桥接 + Vue Vite UI；`start.sh` 自动 npm install / API 回退。

## v0.6.3 — 2026-12-08

- 根目录 `start.sh`：检查依赖、按 api→ui 启动、可选 gateway、stop/help。

## v0.6.2 — 2026-12-08

- 宏源 CTP 依赖布局与对接文档/模板；恢复 brand AppIcon 与 AccentColor。

## v0.6.1 — 2026-12-08

- 按架构文档落盘目录骨架与约定占位。

## v0.6.0 — 2026-12-08

- 前端切换为 Vue 3 + 浏览器，对接 C++ HTTP/WebSocket API；移除 ObjC++ 桥与 Swift 客户端规划。

## v0.5.0 — 2026-12-08

- 重建文档基线；当时默认 Swift 原生同进程客户端（已被 v0.6.0 取代）。
