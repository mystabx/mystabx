# 前端组件规划与使用规范

| 项 | 值 |
| --- | --- |
| 版本 | v0.6.59 |
| 日期 | 2026-12-09（Asia/Shanghai） |
| 状态 | 规划稿：行情图表已接入，基础层与其余模块待建设 |
| 范围 | `ui/src` 下的组件、composables、lib、页面容器 |
| 关联 | [Lightweight Charts 对接](lightweight-charts.md)、[产品设计 §12](../product-design.md) |

本文是 mystabx 前端组件的统一规划与规范。新增组件必须遵守；存量组件按模块逐步迁移，不要求一次性重构。

## 1. 目标

- 统一组件分层、目录、命名、Props/Events/Slots、样式与数据流。
- 避免每个页面重复实现表格、图表、状态、格式化、实时订阅。
- 把 Lightweight Charts、表格、虚拟列表、布局等第三方能力封装在稳定边界内。
- 明确性能、精度、时区、涨跌色、权限、可访问性和验收标准。
- 让交易台、组合、回测、策略、分析等模块可以并行开发而不互相耦合。

## 2. 现状

| 状态 | 内容 |
| --- | --- |
| 已完成 | `lightweight-charts@5.3.0` 接入；`KlineChart.vue`、`IntradayChart.vue`；`lib/chart/*`、`lib/format`、`api/market`；`--mx-*` token；`/api/md/history`；行情页、自选页 |
| 已有市场组件 | `WatchlistPanel`、`QuoteBoard`、`DepthPanel`（1 档）、`TickTape`、`MarketStatusBar`（原 `MdConnectionBar`）、`MiniSparkline` |
| 待建设 | 基础组件层（`BasePanel`/`BaseGrid`）、交易台、组合、回测、策略、分析、资讯、设置、个人资料 |
| 已知遗留 | `KlineChart` 内部取历史（容器组件例外）；盘口仅 1 档；Tick 流水未虚拟化；`useMarketFeed` 仍为 `useMdSocket` 别名，待引用计数 |

现有模块规划以 [产品设计 §12.7–§12.14](../product-design.md) 为准，本文补充组件层面的统一规范。

## 3. 分层架构

```text
views/                          页面容器：路由、查询参数、数据编排
  └─ components/{domain}/       业务组件：行情、交易、组合、回测、策略、分析、资讯、设置
       └─ components/base/      基础组件：面板、表格、状态、数字、表单、布局
            └─ lib/             纯函数：图表适配、格式化、列定义、精度、时间
composables/                    实时订阅、快照、偏好、快捷键、权限
api/                            REST / WS 契约与请求函数
```

依赖方向必须单向：

- `base` 不得依赖任何业务域组件。
- `domain` 可以依赖 `base` 与 `lib`，不得反向依赖 `views`。
- `lib` 只放纯函数和常量，不依赖 Vue 组件。
- `views` 负责取数与编排，不实现可复用的展示细节。
- `api` 只描述传输格式，不包含 UI 格式化逻辑。

## 4. 使用原则

以下为强制规则，代码评审按此检查。

1. **单一职责**：一个组件只解决一个问题。表格、图表、状态、格式化不要混在同一个大组件里。
2. **单向数据流**：数据通过 Props 向下传递，变更通过 Events 向上抛出；禁止子组件直接修改父级数据。
3. **容器与展示分离**：页面或容器组件负责请求、订阅、重连和状态机；展示组件只接收标准化 ViewModel。
4. **业务组件不直连 WebSocket/HTTP**：行情、交易、回测数据由 composables 统一管理。`KlineChart` 当前内部取历史属于过渡性容器例外，后续逐步抽到 `useBarFeed`。
5. **标准化数据**：组件不直接消费后端 DTO；DTO → ViewModel 的映射放在 `lib` 或 composable，页面不散落字段转换。
6. **复用优先**：同一类表格、图表、状态、格式化必须先抽到 `base`/`lib`，禁止复制粘贴后再各自修改。
7. **状态完备**：任何异步组件必须处理 `loading`、`empty`、`error`、`retry` 四种状态；实时组件还要处理 `stale`、`disconnected`、`reconnecting`。
8. **禁止假数据兜底**：不得用 `seedBars`、随机数、上一笔价格伪装连接正常；无数据就展示空态或缺口。
9. **精度统一**：价格、手数、金额必须经过统一的精度函数；交易相关组件不得自行 `toFixed`。
10. **主题统一**：颜色、间距、字体、行高来自主题 token；禁止在业务组件里硬编码颜色值。
11. **依赖纪律**：同一能力只允许一个主库。图表统一 Lightweight Charts；表格统一 `BaseGrid`；虚拟列表统一 `VirtualList`。
12. **可访问性**：交互组件必须可键盘操作、有可见焦点、有 `aria-label`；涨跌不能只靠颜色表达，必须同时有正负号或文字。
13. **权限前置**：会员档位、环境（仿真/实盘）、交易权限通过 `useEntitlements` 判断，组件内不写死档位逻辑。
14. **销毁彻底**：图表、ResizeObserver、WebSocket 订阅、定时器必须在 `onBeforeUnmount` 中释放。

## 5. 目录与命名规范

### 5.1 目录

```text
ui/src/
  api/
    market.ts            # 行情查询、历史 K 线
    trading.ts           # 委托、成交、持仓、资金
    backtest.ts
    strategy.ts
    news.ts
  components/
    base/                # BasePanel、BaseGrid、StatusChip、NumberText...
    markets/             # KlineChart、IntradayChart、DepthPanel、TickTape...
    trading/             # OrderTicket、OrdersTable、PositionsTable...
    portfolio/
    backtest/
    strategy/
    analytics/
    news/
    settings/
    profile/
  composables/
    market/              # useMarketFeed、useDepthFeed、useBarFeed
    trading/             # useTradingFeed、useOrderTicket
    chart/               # useChart
    ui/                  # useUiPreferences、useHotkeys、useEntitlements
  lib/
    chart/               # 已有：time、theme、mapBars、macd、upsert
    grid/                # 列定义、单元格格式化
    format/              # 价格、手数、金额、百分比
  views/backend/         # 页面容器，与路由一一对应
```

### 5.2 命名

| 类型 | 规则 | 示例 |
| --- | --- | --- |
| 组件文件 | PascalCase，业务域由目录表达 | `OrdersTable.vue`、`EquityChart.vue` |
| 基础组件 | `Base` 前缀，仅限通用能力 | `BasePanel.vue`、`BaseGrid.vue` |
| Composable | `use` + 名词 | `useMarketFeed`、`useOrderTicket` |
| 纯函数/文件 | camelCase | `mapBars.ts`、`formatPrice.ts` |
| CSS 类 | kebab-case，业务组件可加域前缀 | `.order-ticket__price` |
| Props | camelCase | `rowKey`、`pricePrecision` |
| Events | 模板中用 kebab-case，定义用 camelCase | `@row-click`、`emit("rowClick")` |
| Slots | 语义化小写 | `header`、`toolbar`、`empty`、`footer` |

禁止使用 `CommonTable.vue`、`MyChart.vue`、`DataList.vue` 这类无法判断职责的名字。

## 6. 组件 API 规范

### 6.1 通用约定

- 使用 `<script setup lang="ts">` 和 `defineProps<...>()`，禁止 `any`。
- Props 只接收已标准化的数据；不要传后端原始 DTO。
- 事件使用 `defineEmits<...>()` 明确类型。
- 复杂组件通过 `defineExpose` 暴露必要方法，例如 `focus()`、`refresh()`、`scrollToRow()`。
- 默认值用 `withDefaults`，布尔值默认 `false`，数值默认显式给出。
- 组件不得读取路由、全局 store 或 localStorage；这些由页面/composable 注入。

### 6.2 BasePanel

| 项 | 约定 |
| --- | --- |
| Props | `title`、`loading`、`error`、`empty`、`collapsible`、`density` |
| Slots | `header`、`toolbar`、`default`、`empty`、`footer` |
| Events | `retry`、`toggle` |
| 要求 | 统一标题栏、边框、内边距、加载骨架、空态、错误重试 |

### 6.3 BaseGrid

| 项 | 约定 |
| --- | --- |
| Props | `rows`、`rowKey`、`columns`、`loading`、`error`、`height`、`density`、`emptyText` |
| Events | `rowClick`、`selectionChange`、`sortChange`、`retry` |
| Slots | `toolbar`、`empty`、`actions` |
| 要求 | 虚拟滚动、列宽持久化、行级更新、数字右对齐、状态列统一渲染 |

表格更新必须按 `rowKey` 做行级替换或 `applyTransaction`，禁止每次推送重建整个 `rows` 数组。

### 6.4 图表组件

| 项 | 约定 |
| --- | --- |
| Props | `data`、`loading`、`error`、`height`、`pricePrecision`、`minMove`、`theme` |
| Events | `crosshairChange`、`visibleRangeChange`、`retry` |
| 要求 | 使用 `shallowRef` 持有实例；`onBeforeUnmount` 调 `chart.remove()`；不把实例放进 `ref` |

图表容器可以取数（如当前 `KlineChart`），但纯图表组件只接收数据；两者在文件命名上区分，例如 `KlineChart.vue`（容器）与 `PriceSeriesChart.vue`（纯展示）。

### 6.5 表单组件

- `FormField` 负责 label、必填、错误文案、帮助文案。
- `NumberInput` 支持 `min`、`max`、`step`、`precision`，手数字段 `step=1`。
- `Select`、`SegmentedControl`、`DateRangePicker` 统一受控用法：`modelValue` + `update:modelValue`。
- 下单表单提交前必须经过本地校验 + 后端预检；按钮在请求中禁用并显示进行中状态。

## 7. 表格规范

### 7.1 列定义

列定义集中放在 `lib/grid/columns.ts`，交易台与组合页共享委托、成交、持仓列。

```ts
export type ColumnDef<T> = {
  key: keyof T | string;
  title: string;
  width?: number;
  minWidth?: number;
  align?: "left" | "right" | "center";
  format?: "price" | "qty" | "money" | "percent" | "text";
  sortable?: boolean;
  pinned?: "left" | "right";
};
```

### 7.2 展示规则

- 价格：按合约 `pricePrecision` / `minMove` 格式化。
- 手数：整数右对齐，不使用千分位时保持紧凑。
- 金额：千分位 + 两位小数，单位在列头标明。
- 涨跌：红涨绿跌，同时保留 `+` / `-` 号。
- 状态：委托状态、连接状态、风控状态统一用 `StatusChip`，不要在单元格里写裸文本。
- 操作列固定右侧，按钮使用文字按钮或图标按钮，必须带 `aria-label`。
- 空值统一显示 `—`，不要显示 `null`、`undefined`、`NaN`。

### 7.3 性能

- 超过 100 行必须虚拟滚动。
- 高频更新只更新变化的行，不重建列定义、不重建表格实例。
- 批量推送在 `requestAnimationFrame` 或 50–100ms 窗口内合并一次。
- 不在单元格 renderer 中做重计算；格式化函数必须轻量、可缓存。

## 8. 图表规范

- 所有金融时间序列统一使用 Lightweight Charts 5.3.0：K 线、分时、净值、回撤、回测曲线。
- 禁止再引入 ECharts / Highcharts / Chart.js 作为第二套金融图表库。
- 图表主题从 `lib/chart/theme.ts` 读取，不在组件里写死颜色。
- 时间统一使用 UTC 秒，展示层做一次北京时间偏移；日线使用 `BusinessDay`。
- 实时更新只 `update` 最后一根；`setData` 仅用于切换合约、周期或全量替换。
- `fitContent()` 只在首次加载或用户主动“回到最新”时调用。
- 超过 1 万点的多年分钟线开启 `enableConflation`，并优先使用区间加载。
- 图表实例必须用 `shallowRef` 或普通变量持有，销毁时 `chart.remove()`。
- 十字光标、可见区间变化通过事件抛出，不在图表组件内部联动其他图表。

## 9. 数据契约与实时规范

### 9.1 统一类型

| 域 | 类型 |
| --- | --- |
| 行情 | `TickData`、`BarData`、`DepthSnapshot`、`IntradayPoint` |
| 交易 | `OrderData`、`TradeData`、`PositionData`、`AccountData`、`TradingSession` |
| 回测 | `BacktestJob`、`BacktestResult`、`BacktestTrade` |
| 策略 | `StrategyDef`、`StrategyInstance`、`StrategyParam` |
| 资讯 | `NewsItem`、`NewsTag` |

命名沿用 vnpy 风格，避免 `OrderItem`、`PositionRow` 等页面私有命名扩散到 API 层。

### 9.2 快照 + 增量

```text
连接建立 / 重连
  → 拉取 REST 全量快照
  → 建立 WS 增量订阅
  → 按主键合并到本地状态
  → 序号缺口或校验失败时重新拉快照
```

- 行情订阅按合约集合做引用计数，多个组件订阅同一合约只保留一条连接。
- 交易快照必须包含会话标识；重连后先拉快照再接增量。
- 委托请求必须带幂等 ID；重复提交不得产生重复报单。
- 所有请求使用 `AbortController`，切换合约或页面时取消旧请求。

### 9.3 时间与精度

- 后端返回真实 Unix 秒；前端只偏移一次。
- 交易日、夜盘归属、换月由后端计算，前端不自行推断。
- 价格精度来自合约元数据；组件通过 Props 接收，不读全局常量。
- 成交量统一为周期增量，不使用交易所累计值。

## 10. 样式与主题规范

### 10.1 主题 Token

在全局样式定义，业务组件只引用变量：

```css
:root {
  --mx-bg: #0d1117;
  --mx-panel: #11161d;
  --mx-border: #30363d;
  --mx-text: #c9d1d9;
  --mx-muted: #8b949e;
  --mx-up: #f23645;
  --mx-down: #089981;
  --mx-accent: #58a6ff;
  --mx-warn: #f0b90b;
  --mx-danger: #f85149;
  --mx-row-height: 32px;
}
```

- 默认红涨绿跌；设置页可切换，但切换只改变量，不重建图表和表格。
- 密度分 `compact` / `comfortable`，通过 `--mx-row-height` 和间距变量控制。
- 数字字体使用 `font-variant-numeric: tabular-nums`，价格列使用等宽数字。
- 业务组件使用 `<style scoped>`；禁止全局覆盖第三方组件内部类名，主题通过官方 API 或 CSS 变量传入。
- 禁止在 `.vue` 中散落十六进制颜色；新增颜色先进入主题 token。

## 11. 状态、权限与快捷键

- 跨页面状态优先用模块级 composable 单例（如 `useWatchlist`、`useAuth`）；暂不引入 Pinia，等跨模块状态明显复杂后再评审。
- 页面内状态留在页面或专用 composable，不提升到全局。
- `useUiPreferences` 管理涨跌色、密度、主题、图表默认周期，key 统一 `mystabx.ui.*`。
- `useEntitlements` 统一判断 Lite/Pro/Ultra 与仿真/实盘权限；组件只接收布尔结果。
- `useHotkeys` 支持作用域，离开交易台自动解绑；快捷键不得覆盖浏览器保留键。
- 下单、撤单、全部撤单必须有确认或二次确认，并显示请求中状态。

## 12. 第三方库使用规范

| 库 | 用途 | 使用边界 |
| --- | --- | --- |
| `lightweight-charts` 5.3.0 | 所有金融时间序列 | 必须经 `lib/chart`；禁止 v4 API；页面不得直接创建实例 |
| AG Grid Community（规划） | 委托、成交、持仓、回测、分析表格 | 只能通过 `BaseGrid` 使用；页面不直接 import AG Grid |
| RevoGrid（备选） | 轻量表格替代 | 仅在 `BaseGrid` 内部替换，页面无感知 |
| `@tanstack/vue-virtual`（规划） | Tick 流水、资讯、日志 | 只能通过 `VirtualList` 使用 |
| Dockview Vue（后期） | 可拖拽交易工作区 | 首版不做；确认需要工作区再引入 |
| Element Plus / Ant Design Vue | 通用 UI | 不引入；使用 `components/base` 自研基础层 |

新增依赖必须经过评审，至少说明：许可证、Vue 3 支持、包体大小、维护活跃度、是否有可替代方案、由谁维护。

## 13. 模块组件清单

### 13.1 行情

| 组件 | 状态 | 优先级 | 说明 |
| --- | --- | --- | --- |
| `KlineChart` | 已接入 | P0 | LWC 主图，多 pane，历史 + 实时 |
| `IntradayChart` | 已接入 | P0 | 分时 + VWAP |
| `QuoteBoard` | 已有 | P0 | 主报价卡 |
| `WatchlistPanel` | 已有 | P0 | 搜索、分组、自选 |
| `DepthPanel` | 已有 1 档 | P0 | 扩到 5/10 档，支持点击回填 |
| `TickTape` | 已有 | P0 | 改虚拟列表，限制缓冲条数 |
| `MarketStatusBar` | 已接入 | P0 | 连接、来源、环境、延迟、最后 Tick（原 `MdConnectionBar`） |
| `ContractInfoBar` | 新增 | P0 | 最新、涨跌、高低、成交、持仓、涨跌停、结算（现嵌在 `QuoteBoard` 头） |

### 13.2 交易台

| 组件 | 优先级 | 说明 |
| --- | --- | --- |
| `TradingSessionBar` | P1 | 会话、资金、环境、交易状态 |
| `OrderTicket` | P1 | 开平、投机/套保、限价/市价、手数、可平量、保证金估算、校验 |
| `DepthLadder` | P1 | 盘口阶梯，点击价格带入委托 |
| `BlotterTabs` | P1 | 委托 / 成交 / 持仓切换 |
| `OrdersTable` | P1 | 活动委托、撤单、全部撤单 |
| `TradesTable` | P1 | 当日成交 |
| `PositionsTable` | P1 | 持仓、可用、今昨仓、均价、浮盈、保证金、风险度 |
| `PreTradeCheckList` | P1 | 资金、持仓、涨跌停、交易时段预检 |
| `AccountSummary` | P1 | 权益、可用、保证金、风险度、当日盈亏 |

### 13.3 组合与分析

| 组件 | 优先级 | 说明 |
| --- | --- | --- |
| `PortfolioHeader` | P2 | 权益、累计收益、最大回撤、仓位 |
| `EquityChart` | P2 | LWC 净值曲线 |
| `ExchangeSummary` | P2 | 分交易所汇总 |
| `PositionAllocation` | P2 | CSS/SVG 持仓分布 |
| `AnalyticsHubCards` | P2 | 分析入口 |
| `PositionStructureView` | P2 | 持仓结构 |
| `TradeDistributionView` | P2 | 成交分布 |
| `PerfAttributionView` | P2 | 绩效归因 |

### 13.4 回测与策略

| 组件 | 优先级 | 说明 |
| --- | --- | --- |
| `BacktestJobList` | P3 | 历史任务 |
| `BacktestCreateForm` | P3 | 创建表单 |
| `BacktestProgress` | P3 | 进度与状态 |
| `BacktestResultPanel` | P3 | 指标、曲线、成交 |
| `EquityCurveChart` | P3 | LWC 净值 |
| `DrawdownChart` | P3 | LWC 回撤 |
| `BacktestTradeTable` | P3 | 复用 `BaseGrid` |
| `StrategyList` | P3 | 策略列表 |
| `StrategyDetail` | P3 | 详情 |
| `ParamSchemaTable` / `ParamForm` | P3 | 参数 schema 与表单 |
| `StrategyStatusBadge` | P3 | 运行状态 |
| `StrategyLogViewer` | P3 | 日志，虚拟列表 |
| `StrategySignalList` | P3 | 信号列表 |

### 13.5 资讯、设置、个人资料

| 组件 | 优先级 | 说明 |
| --- | --- | --- |
| `NewsToolbar` / `NewsList` / `NewsDetail` | P4 | 搜索、列表、详情 |
| `AppearanceSection` | P4 | 主题、涨跌色、密度 |
| `TradingPrefsSection` | P4 | 默认手数、下单确认、快捷键 |
| `EnvCredentialsSection` | P4 | 环境与脱敏凭证 |
| `AboutSection` | P4 | 版本与许可 |
| `ProfileHeader` / `AccountSummary` / `SessionsTable` | P4 | 账号、档位、会话 |

## 14. 性能规范

| 场景 | 规则 |
| --- | --- |
| 表格 | >100 行虚拟滚动；按主键行级更新；批量合并 |
| Tick 流水 | 环形缓冲，默认最多 500–1000 条；暂停后停止插入 |
| 图表 | 实时 `update`；`setData` 仅切合约/周期；`fitContent` 仅首次 |
| 多年分钟线 | 区间分页 + `enableConflation`；首屏不超过 2 万根 |
| 指标计算 | 历史指标后端算；前端只算最后一根或小窗口 |
| 大数组 | 使用 `shallowRef` / `markRaw`；禁止深监听 |
| 请求 | `AbortController` + 请求序号，丢弃过期响应 |
| 渲染 | 高频推送按帧或 50–100ms 合并，不逐条触发 Vue 更新 |

## 15. 测试与验收

### 15.1 组件 Definition of Done

- [ ] Props、Events、Slots 有类型和默认值。
- [ ] `loading`、`empty`、`error`、`retry` 四态齐全。
- [ ] 键盘可操作，焦点可见，关键控件有 `aria-label`。
- [ ] 涨跌色同时有符号或文字，不仅靠颜色。
- [ ] 精度、手数、金额格式化走统一函数。
- [ ] 组件销毁后无残留定时器、订阅、ResizeObserver、图表实例。
- [ ] 大列表 / 高频更新场景有性能说明或基准。
- [ ] 在组件预览页可独立展示。
- [ ] `vue-tsc` 通过。
- [ ] 至少覆盖一个空态、一个错误态、一个边界值。

### 15.2 验收场景

- 行情断线 → 提示 → 自动重连 → 先快照后增量，无重复 Tick。
- 切换合约 → 旧请求取消，图表与盘口不串数据。
- 下单 → 本地校验 → 预检 → 提交 → 委托状态推送 → 成交/持仓更新。
- 撤单 → 二次确认 → 状态更新 → 失败提示可见。
- 路由切换 → 图表销毁、WS 引用计数归零、无多余 canvas。
- 切换涨跌色/密度 → 所有页面同步生效，不重建图表。

## 16. 实施顺序

| 阶段 | 内容 | 验收 |
| --- | --- | --- |
| P0 | 基础组件层；行情图表收尾；盘口 5 档；Tick 流水虚拟化；`useMarketFeed` | 行情/自选完成迁移，基础组件可独立预览 |
| P1 | 交易台：会话栏、下单板、盘口阶梯、委托/成交/持仓、撤单、预检 | 仿真环境可完成报单、撤单、持仓刷新 |
| P2 | 组合与分析：指标卡、净值、持仓分布、分析子视图 | 组合页与交易台共享表格列定义 |
| P3 | 回测与策略：任务、结果、净值/回撤、参数、日志、信号 | 回测任务可创建并查看结果 |
| P4 | 资讯、设置、个人资料 | 所有后台菜单脱离 `BackendStubPage` |

## 17. 迁移说明

- `KlineChart.vue`、`IntradayChart.vue` 保留为行情容器组件；后续把历史取数抽到 `useBarFeed`，组件只负责图表生命周期。
- `DepthPanel` 扩档时保持现有 Props 兼容，交易台通过点击事件复用。
- `TickTape` 改用 `VirtualList`，保留暂停、清空、方向着色。
- `useMarketFeed`（现为 `useMdSocket` 别名）后续增加引用计数、批量推送、序号缺口检测。
- `chartBars.ts` 只保留周期定义和必要的实时聚合；指标在 `lib/chart/indicators`；旧的 SVG 合成与兜底逻辑不再恢复。
- 格式化统一走 `lib/format`；行情 REST 走 `api/market`；涨跌色用 `--mx-up` / `--mx-down`。
- 新页面一律替换 `BackendStubPage`，不得在 stub 上继续堆业务逻辑。

## 18. 参考

- [Lightweight Charts 对接](lightweight-charts.md)
- [产品设计 §12 后台模块](../product-design.md)
- [前端路由与菜单](../../ui/src/components/nav/navConfig.ts)
- [行情页实现](../../ui/src/views/backend/markets/MarketsPage.vue)
- [图表工具库](../../ui/src/lib/chart/index.ts)
