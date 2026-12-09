---
access: lite
---

# 期货 K 线与分时图：Lightweight Charts 对接

| 项 | 值 |
| --- | --- |
| 版本 | v0.6.61 |
| 日期 | 2026-12-09（Asia/Shanghai） |
| 状态 | 已接入（行情 / 自选；历史经 `/api/md/history`，Parquet 优先） |
| 依赖 | `lightweight-charts@5.3.0`（Apache-2.0） |
| 数据 | `data/history/{daily,minute1,minute5,tick}`，Tick 自 2020 年起 |
| 目标 | 替换现有 SVG 图表，支持 2020 年至今的 K 线、分时、成交量与 MACD |

## 1. 结论

选用 **TradingView Lightweight Charts 5.3.0**，K 线与分时图共用一个封装层，不引入 Vue 包装库。

理由：

- 金融图表专用，K 线、折线、面积、柱状图、多 pane、十字光标、价格线都是内置能力。
- Canvas 渲染，十万级数据点可用；v5.1 起提供 `enableConflation`，多年分钟线缩放到全局时不会卡顿。
- 时间轴按数据点等距排布，周末、夜盘休市不会留下大片空白，符合期货连续显示习惯。
- Apache-2.0，约 45 KB gzip，无 TradingView 商用授权限制。
- v5 的 pane 机制可以把 K 线、成交量、MACD 放在同一图表内，时间轴和十字光标自动联动。

能力边界要先讲清楚，避免后期返工：

| 能力 | 是否支持 | 说明 |
| --- | --- | --- |
| K 线 / 分时 / 成交量 / MACD 副图 | 支持 | 多 pane 或 overlay |
| 指标计算 | 不内置 | MA、MACD、RSI 需自行计算或后端返回 |
| 画线工具、斐波那契、区间统计 | 不支持 | 需要这类能力应改用 KLineChart 或自行实现 primitive |
| 订单流、Footprint、Volume Profile | 不支持 | 需要自定义 series/primitive，成本高 |
| 多图十字光标联动 | 支持 | `setCrosshairPosition` + 逻辑区间同步 |
| 主题切换 | 支持 | `applyOptions`，无需重建实例 |
| 截图导出 | 支持 | `chart.takeScreenshot()` |

## 2. 意见整理（关键决策）

1. **数据在后端聚合，前端只负责画。** 2020 年至今的原始 Tick 有数百万到上千万条，浏览器端聚合既慢又浪费内存。
2. **K 线与分时图分开建模。** K 线读 `daily/minute1/minute5`，分时只读单个交易日的 `tick`，不要用同一套聚合逻辑硬套。
3. **固定 5.3.0 版本。** 社区大量教程仍是 v4 写法，v5 已改为 `addSeries`，包装库也普遍滞后，直接用官方 API 最稳。
4. **时间统一用 UTC 秒。** 后端返回真实 Unix 秒，前端只做一次北京时间偏移；禁止前后端各偏移一次。
5. **涨红跌绿。** Lightweight Charts 默认是绿涨红跌，必须显式改成国内习惯。
6. **不要在前端造数据。** 现有 `seedBars` 的合成 K 线必须移除，历史数据缺失就用缺口标记，不能补假数据。
7. **先做只读行情，再做交易标记。** 换月、成交、信号等 marker 放到第二阶段，避免首版范围失控。

## 3. 版本与安装

```bash
npm i lightweight-charts@5.3.0
```

注意：

- v5 起只提供 ESM，不再支持 CommonJS。Vite 项目可直接使用。
- 如果未来做 SSR，必须在客户端动态导入，模块顶层会访问 `window`。
- Apache-2.0 许可，保留依赖中的 LICENSE/NOTICE 即可，无需在界面展示 TradingView 标识。

## 4. 数据契约

### 4.1 前端类型

```ts
import type { BusinessDay, UTCTimestamp } from "lightweight-charts";

/** 统一 K 线；time 为 UTC 秒，日线用 BusinessDay。 */
export type BarData = {
  time: UTCTimestamp | BusinessDay;
  open: number;
  high: number;
  low: number;
  close: number;
  volume: number;
};

/** 分时点：最新价与当日累计均价。 */
export type IntradayPoint = {
  time: UTCTimestamp;
  price: number;
  avgPrice: number;
  volume: number;
};
```

命名建议沿用 vnpy 习惯：后端 DTO 用 `TickData`、`BarData`、`BarGenerator`，前端图表类型用 `BarData` / `IntradayPoint`，避免 `KLineItem`、`Candle` 等混用。

### 4.2 硬性规则

| 规则 | 说明 |
| --- | --- |
| 时间单位 | `UTCTimestamp` 是**秒**，不是毫秒；JS `Date.now()` 必须除以 1000 |
| 严格升序 | 同一 series 内时间必须严格递增，重复时间会被静默覆盖或丢弃 |
| 单一时间格式 | 同一 series 不能混用 `BusinessDay` 和 `UTCTimestamp` |
| 日线格式 | 字符串必须是补零的 `YYYY-MM-DD`；建议直接传 `{ year, month, day }` |
| 成交量 | 传每个周期内的增量，不是交易所累计成交量 |
| 价格精度 | 用合约的 `price_tick` 设置 `precision` / `minMove`，不要传浮点尾差 |
| 无效值 | `last <= 0`、`NaN`、`null` 的 Tick 在入库或接口层过滤 |

`data/ticks/*.csv` 中的 `volume` 是累计值，例如 `7207 → 7267 → 7903`，聚合成 bar 时必须做差分，并处理换日、换合约后的回绕。

## 5. 后端接口建议

```http
GET /api/md/history?symbol=RB2701&period=1m&from=2020-01-01&to=2026-12-09&limit=20000
```

```json
{
  "symbol": "RB2701",
  "period": "1m",
  "source": "history",
  "bars": [
    { "ts": 1577836800, "o": 3500, "h": 3510, "l": 3495, "c": 3505, "v": 120 }
  ],
  "next": null
}
```

约束：

- `ts` 是**真实 UTC 秒**；前端只加一次 `+08:00` 用于显示。
- `limit` 默认 20000，最大 50000；`from/to` 用于分页，`next` 返回下一页游标或 `null`。
- 后端按 `year/month/day` 分区裁剪，用 DuckDB / Polars / PyArrow 读取 `data/history` 下的 Parquet，不要全表扫描。
- 同一合约的热点区间做进程内缓存，缓存键包含 `symbol + period + from + to`。
- 前端切换合约时用 `AbortController` 取消旧请求，避免慢响应覆盖新合约。

### 5.1 合约代码归一化

这是实际接入最容易漏的一层：

| 来源 | 形式 | 示例 |
| --- | --- | --- |
| 前端 `inst` | 小写、无交易所后缀 | `rb2701`、`c2705` |
| Hive 目录 | 大写 | `RB2701`、`C2701` |
| 郑商所 | 三位年份 | `SH701`、`CF705` |
| 主力连续 | 中文目录 | `fb主力连续` |

接口层必须做**大小写归一 + 主力连续映射**，映射表来自 `data/meta/contracts.json` 与 `data/meta/main_contract.json`。不要对郑商所代码做简单补零。

## 6. 前端接入

### 6.1 初始化

```ts
import {
  createChart,
  ColorType,
  CrosshairMode,
  type IChartApi,
} from "lightweight-charts";

const chart: IChartApi = createChart(container, {
  autoSize: true,
  layout: {
    background: { type: ColorType.Solid, color: "#0d1117" },
    textColor: "#c9d1d9",
    panes: {
      separatorColor: "#30363d",
      separatorHoverColor: "rgba(88,166,255,.2)",
      enableResize: true,
    },
  },
  grid: {
    vertLines: { color: "#161b22" },
    horzLines: { color: "#161b22" },
  },
  crosshair: { mode: CrosshairMode.Normal },
  rightPriceScale: { borderColor: "#30363d" },
  timeScale: {
    borderColor: "#30363d",
    timeVisible: true,
    secondsVisible: false,
    rightOffset: 4,
    barSpacing: 6,
  },
  localization: { locale: "zh-CN" },
});
```

容器必须有明确高度；下面的三 pane 示例请给 540px，分时图用 320px 即可：

```css
.chart-host {
  position: relative;
  width: 100%;
  height: 540px;
}
```

### 6.2 K 线 + 成交量 + MACD

v5 的第三个参数是 pane 下标；不传则落在 pane 0。

```ts
import {
  CandlestickSeries,
  HistogramSeries,
  LineSeries,
} from "lightweight-charts";

const candleSeries = chart.addSeries(CandlestickSeries, {
  upColor: "#f23645",
  downColor: "#089981",
  borderVisible: false,
  wickUpColor: "#f23645",
  wickDownColor: "#089981",
  priceFormat: { type: "price", precision: 0, minMove: 1 },
});

const volumeSeries = chart.addSeries(
  HistogramSeries,
  {
    priceFormat: { type: "volume" },
    priceLineVisible: false,
    lastValueVisible: false,
  },
  1,
);

const macdHist = chart.addSeries(
  HistogramSeries,
  { priceLineVisible: false, lastValueVisible: false },
  2,
);
const difSeries = chart.addSeries(
  LineSeries,
  { color: "#f0b90b", lineWidth: 1, priceLineVisible: false, lastValueVisible: false },
  2,
);
const deaSeries = chart.addSeries(
  LineSeries,
  { color: "#58a6ff", lineWidth: 1, priceLineVisible: false, lastValueVisible: false },
  2,
);

chart.panes()[1].setHeight(90);
chart.panes()[2].setHeight(110);
chart.panes()[0].setHeight(300);
```

数据写入：

```ts
candleSeries.setData(
  bars.map((b) => ({
    time: b.time,
    open: b.open,
    high: b.high,
    low: b.low,
    close: b.close,
  })),
);

volumeSeries.setData(
  bars.map((b) => ({
    time: b.time,
    value: b.volume,
    color: b.close >= b.open ? "rgba(242,54,69,.5)" : "rgba(8,153,129,.5)",
  })),
);
```

MACD 可以前端计算，也可以后端直接返回。2020 年至今的分钟线建议后端算好，前端只画。

### 6.3 分时图

分时用一条价格线 + 一条当日均价线 + 成交量柱。价格线建议用 `BaselineSeries`，以昨收为基准自动变色。

```ts
import { BaselineSeries, HistogramSeries, LineSeries } from "lightweight-charts";

const priceSeries = chart.addSeries(BaselineSeries, {
  baseValue: { type: "price", price: preClose },
  topLineColor: "#f23645",
  topFillColor1: "rgba(242,54,69,.28)",
  topFillColor2: "rgba(242,54,69,.02)",
  bottomLineColor: "#089981",
  bottomFillColor1: "rgba(8,153,129,.02)",
  bottomFillColor2: "rgba(8,153,129,.28)",
  priceLineVisible: false,
});

const avgSeries = chart.addSeries(LineSeries, {
  color: "#f0b90b",
  lineWidth: 1,
  priceLineVisible: false,
  lastValueVisible: false,
  crosshairMarkerVisible: false,
});

priceSeries.setData(points.map((p) => ({ time: p.time, value: p.price })));
avgSeries.setData(points.map((p) => ({ time: p.time, value: p.avgPrice })));
```

分时要点：

- 当日均价是**成交量加权**：`Σ(price × vol) / Σvol`，不是简单算术平均。
- 只加载单个交易日，避免跨日出现横跳。
- 昨收、结算价用 `createPriceLine` 画虚线，不要塞进 series 数据。
- 分时不需要 MACD pane，成交量放 pane 1 即可。

### 6.4 实时更新

```ts
import type { ISeriesApi, UTCTimestamp } from "lightweight-charts";

type LiveBar = {
  time: UTCTimestamp;
  open: number;
  high: number;
  low: number;
  close: number;
};

/** 只更新最后一根，或追加新 bar；不要每次 tick 都 setData。仅用于分钟线。 */
function upsertBar(series: ISeriesApi<"Candlestick">, bar: LiveBar) {
  const data = series.data();
  const last = data[data.length - 1];
  const lastTime = last && typeof last.time === "number" ? last.time : -Infinity;

  if (bar.time >= lastTime) {
    series.update(bar);
    return;
  }

  // v5 支持 historicalUpdate；5.3 修复了目标时间不存在时的边界问题
  series.update(bar, true);
}
```

成交量柱的 `update` 也必须带 `color`，否则颜色会沿用旧值。

实时链路：

```text
WS /ws/md tick
  → 前端 BarGenerator（只维护最后一根）
  → candleSeries.update / volumeSeries.update
  → 新周期开始时追加一根
```

### 6.5 Vue 生命周期

```ts
import { onBeforeUnmount, onMounted, ref, shallowRef } from "vue";

const host = ref<HTMLDivElement | null>(null);
const chartRef = shallowRef<IChartApi | null>(null);

onMounted(() => {
  if (!host.value) return;
  chartRef.value = createChart(host.value, options);
  // 创建 series、订阅事件
});

onBeforeUnmount(() => {
  chartRef.value?.remove();
  chartRef.value = null;
});
```

要点：

- 图表实例放 `shallowRef` 或普通变量，**不要** `ref(chart)`，否则会被 Vue 代理，性能和类型都会出问题。
- `chart.remove()` 必须调用，否则 HMR 或路由切换会叠加 canvas。
- 所有 `subscribe*` 的监听在销毁时取消，或直接依赖 `remove()`。
- 容器用 `v-show` 隐藏后宽度可能变 0，重新显示时依赖 `autoSize` 会自动恢复；如果用 `v-if`，请在挂载后再创建图表。

## 7. 期货业务要点

### 7.1 交易日与夜盘

- 夜盘归属**下一个交易日**，日线日期取交易日，不取自然日。
- 国内夜盘通常 21:00 开始，20:55–20:59 为集合竞价；不同品种收盘时间不同，不能全局硬编码。
- 20:59 的集合竞价成交建议并入 21:00 的第一根分钟线，或在数据层标记，避免出现一根孤立的 20:59 bar。
- 周日晚上、节假日前夜是否开夜盘，以 `data/meta/calendar.json` 为准。
- Lightweight Charts 的时间轴是 ordinal，缺失的交易日不会留空；如果整天缺数据，折线会直接跨过去，看起来像连续行情。需要断点时插入只含 `time` 的 whitespace 数据项（如 `{ time }`），或做缺口标记。

### 7.2 主连换月

- Hive 中 `kind=continuous` 已按主力连续拼接，但换月当天仍有价格跳空。
- 换月日必须打 marker，或由后端提供复权后的连续价格；不能假设价格连续。
- 主力映射变化以 `data/meta/main_contract.json` 为准。

### 7.3 聚合规则

- 分钟线时间取**周期开始时间**：10:02 的 Tick 属于 10:00 的 5 分钟 bar。
- 桶边界用 `Math.floor(tsMs / periodMs) * periodMs`，分钟、5 分钟、15 分钟、1 小时都对齐整点，夜盘 21:00 也能正确落桶。
- 日线直接读 `daily` 分区，不要用 Tick 聚合。
- 每个桶的 `open` 取第一笔有效成交，`close` 取最后一笔，`high/low` 取极值，`volume` 取累计值差分。
- 最后一根 bar 是“未完成 bar”，只能 `update`，不能当成历史数据缓存。

### 7.4 时间与时区

Lightweight Charts **不做时区转换**，所有时间按 UTC 解释。官方推荐的做法是把时间戳平移到目标时区后传入。

```ts
const CN_OFFSET_SECONDS = 8 * 3600;

/** 后端返回真实 UTC 秒；这里只偏移一次，让图表按北京时间显示。 */
export function toChartTime(utcSeconds: number): UTCTimestamp {
  return (utcSeconds + CN_OFFSET_SECONDS) as UTCTimestamp;
}
```

- 日线用 `BusinessDay`（`{ year, month, day }`），**不要**做时区偏移，否则会出现差一天。
- 分钟线、分时统一偏移 `+8h`。中国无夏令时，固定偏移是安全的。
- 禁止“后端已偏移 + 前端再偏移”，这会把夜盘显示到第二天。
- 如果改为 formatter 方案，只改 `tickMarkFormatter` / `timeFormatter`，不要同时偏移数据，否则会双重修正。

### 7.5 数据缺口

`data/meta/tick_completeness.parquet` 记录了 Tick 完整度。接口应返回缺口区间，前端可以：

- 在缺口处插入 whitespace，折线断开；
- 或在缺口开始/结束打 marker；
- 不要用上一笔价格填充，除非产品明确要求。

## 8. 性能预算

| 场景 | 数据量 | 策略 |
| --- | --- | --- |
| 日 K（2020 至今） | 约 1500 根 | 一次加载，`fitContent` |
| 1 分钟（1 年） | 约 5 万根 | 按区间加载，首屏 ≤ 2 万根 |
| 1 分钟（2020 至今） | 约 30 万根 | 分页 + `enableConflation` + `precomputeConflationOnInit` |
| 分时（单日 Tick） | 2–5 万条 | 直接画折线，必要时按 3–5 秒降采样 |
| 实时更新 | 每秒 2–10 条 | 只 `update` 最后一根，不 `setData` |

大数据量打开压缩：

```ts
chart.applyOptions({
  timeScale: {
    enableConflation: true,
    precomputeConflationOnInit: true,
    precomputeConflationPriority: "background",
  },
});
```

`enableConflation` 适合几万点以上的数据集；常规日 K 无需开启。

## 9. 常见坑（社区高频反馈）

| # | 现象 | 原因 | 规避 |
| --- | --- | --- | --- |
| 1 | `addCandlestickSeries is not a function` | 照抄 v4 教程 | v5 改为 `chart.addSeries(CandlestickSeries, options)`，并单独导入 series 类型 |
| 2 | `series.setMarkers is not a function` | v5 把 marker 拆成插件 | `createSeriesMarkers(series, markers)` |
| 3 | watermark 配置不生效 | v5 移到插件 | `createTextWatermark(chart.panes()[0], options)` |
| 4 | 图表空白、时间显示成 1970 | 传了毫秒时间戳 | 统一除以 1000，转为 `UTCTimestamp` |
| 5 | 报错 `data must be asc ordered by time` | 历史与实时数据拼接后乱序 | 写入前排序、去重，同时间保留最后一笔 |
| 6 | 某些点莫名消失 | 时间重复 | 按时间去重；v5 对重复时间会覆盖 |
| 7 | 日 K 差一天 | 日线用了北京时间 0 点时间戳 | 日线用 `BusinessDay`；字符串补零为 `YYYY-MM-DD` |
| 8 | 生产环境日期解析异常 | `2024-1-5` 这类非补零字符串 | 5.3 起所有构建都会校验，必须补零或传对象 |
| 9 | 回填历史 bar 报错 | 对旧时间调用普通 `update` | 用 `update(bar, true)`（5.3 修复了边界问题）；批量回填用 `setData` |
| 10 | 每次行情推送图就跳回最新 | 用 `setData` 驱动实时更新 | 实时用 `update`；`setData` 只在切合约/切周期时调用 |
| 11 | 切换周期后缩放位置丢失 | `setData` 会重置时间轴 | 替换数据后恢复 `getVisibleLogicalRange()` |
| 12 | 容器有宽没高，图表不显示 | 容器高度为 0 | 设置明确高度；用 `autoSize` + `ResizeObserver` |
| 13 | 切到后台 tab 后图空白 | `display:none` 导致宽度 0 | 显示后重新 `applyOptions` 或等待一帧再 `fitContent` |
| 14 | Vue 控制台报 Proxy 相关错误 | `ref(chart)` 代理了图表实例 | 用 `shallowRef` 或普通变量 |
| 15 | 路由切换后出现多个 canvas | 未销毁实例 | `onBeforeUnmount` 调 `chart.remove()` |
| 16 | 成交量柱高得离谱 | 传了交易所累计成交量 | 做差分，并处理换日回绕 |
| 17 | 涨跌颜色和国内相反 | 默认绿涨红跌 | 显式设置 `upColor` 红、`downColor` 绿 |
| 18 | 价格出现 3071.0000001 | 浮点误差 + 精度未设 | 设 `priceFormat.precision/minMove`，后端按最小变动价位取整 |
| 19 | 用户一滚就被拉回最新 | 每次更新都 `scrollToRealTime` | 只在首次加载或用户点“回到最新”时调用 |
| 20 | 十字光标联动死循环 | 双向订阅互相触发 | 加 `syncing` 标志位，或只允许主图驱动副图 |
| 21 | 换月日价格断层，缩放异常 | 主连未复权 | 后端复权或打 marker，前端不要自行平滑 |
| 22 | 缺口看起来像连续行情 | ordinal 时间轴不保留空档 | 用 whitespace 或缺口 marker 显式标记 |
| 23 | 大量 marker 卡顿 | marker 按点渲染，数量过多 | 只标关键事件；普通 Tick 不要做 marker |
| 24 | 移动端缩放/滚动冲突 | 默认手势与页面滚动叠加 | 配置 `handleScroll` / `handleScale`，必要时阻止容器默认手势 |
| 25 | 引入包装库后类型/API 对不上 | 社区 wrapper 滞后 v5 | 直接用官方 API，封装自己的 composable |

## 10. 别人踩坑后的好经验与创意

### 10.1 已验证的好做法

- **十字光标 OHLC 浮层**：订阅 `subscribeCrosshairMove`，从 `param.seriesData.get(candleSeries)` 取当前 bar，显示开高低收、涨跌幅、成交量。比把数值画在 canvas 上更清晰。
- **分时用 BaselineSeries**：以昨收为 `baseValue`，价格在昨收上方自动红、下方自动绿，省掉手工分段着色。
- **均价线用 VWAP**：分时图没有均价线会显得空，VWAP 也是最常用的盘中强弱参考。
- **切周期保留视窗**：切换 1m/5m/15m 时记录 `getVisibleLogicalRange()`，`setData` 后恢复，用户不会被弹回最新。
- **无限历史**：订阅 `subscribeVisibleLogicalRangeChange`，当 `range.from < 10` 时向前加载半年数据；加载后恢复逻辑区间，避免跳动。
- **主连换月 marker**：用 `createSeriesMarkers` 在换月日打 `arrowDown`，比在图上写文字更轻。
- **关键价格线**：昨收、结算价、涨跌停用 `createPriceLine` 画虚线，`axisLabelVisible: true`，比额外 series 更省。
- **主题切换不重建**：`chart.applyOptions({ layout: { background, textColor } })` 即可，重建会丢失缩放位置。
- **截图导出**：`chart.takeScreenshot()` 可直接生成 canvas，用于复盘报告或分享。
- **数据压缩**：多年分钟线缩放到全局时开启 `enableConflation`，官方实测缩放性能有数量级提升。
- **可访问性**：官方 5.2.1 提供 Accessibility 插件，键盘导航和 ARIA 标记可以直接复用。

### 10.2 可以做的产品化创意

- **主图 + 分时双图联动**：左侧日 K，右侧当日分时，十字光标和可见区间双向同步，适合盘中复盘。
- **多周期联动**：1 小时主图与 5 分钟副图共享十字光标，点击大周期 bar 自动定位小周期区间。
- **换月/交割提示**：主连换月、临近交割、保证金调整用 marker + tooltip 提示。
- **交易信号叠加**：策略买卖点用 marker，成交均价用 price line，避免把交易信息混进 K 线数据。
- **价差/比价图**：同一 pane 叠加两个合约的归一化价格，或单独做价差 series。
- **合约对比**：主力与次主力叠加，统一归一化到 100，比较相对强弱。
- **复盘播放**：按时间逐步 `update`，配合播放/暂停/倍速，适合培训与策略复盘。
- **区间统计**：框选区间后在后端计算涨跌幅、振幅、成交量、持仓变化，再用浮层展示；LWC 本身不做区间统计。

## 11. 与现有代码的迁移

已落地（v0.6.61）：

- `ui/src/components/markets/KlineChart.vue` / `IntradayChart.vue`（lightweight-charts 5.3.0）
- `ui/src/lib/chart/`：时间偏移、主题（红涨绿跌）、MACD、`upsertBar`
- `QuoteBoard.vue`、`WatchlistPage.vue` 已切换；旧 SVG `PriceChart` / `IntradayAreaChart` / `MacdPane` 已删
- `seedBars` / `mergeLiveBars` 已移除；`aggregateBars` 仅保留实时尾部聚合
- `GET /api/md/history`：Vite → `md.history_cli` / Python 桥；**Hive Parquet 分区裁剪优先**，回退 `history_db` + `ticks` CSV（见 [history-data-read.md](../guides/history-data-read.md)）；C++ `server_api` 尚未内置该路由

仍待：主连换月 marker、缺口 whitespace、C++ 同构 history、无限历史 `next` 分页、全量多年一次拉齐的性能调优。

## 12. 验收清单

- [ ] 2020 年至今日 K 能一次加载，首屏无明显等待。
- [ ] 1 分钟线按月加载，缩放、拖动流畅。
- [ ] 分时单日 Tick 完整，均价线与成交量正确。
- [ ] 20:59 集合竞价、21:00 夜盘、日盘归属正确。
- [ ] 北京时间显示与交易所一致，日 K 不差一天。
- [ ] 实时 Tick 更新只改最后一根，不重置缩放位置。
- [ ] 切换合约、周期无残留数据、无重复请求。
- [ ] 路由切换后无多余 canvas，内存不持续增长。
- [ ] 涨红跌绿，价格精度与最小变动价位一致。
- [ ] 容器 resize、隐藏 tab 恢复后图表正常。
- [ ] 主连换月有 marker 或复权说明。
- [ ] 数据缺口有明确标记，不用假数据填充。
- [ ] 断线重连后先补历史再续实时，无重复 bar。
- [ ] 大数据量开启 conflation 后缩放不卡顿。

## 13. 参考

官方文档：

- [Getting started](https://tradingview.github.io/lightweight-charts/docs)
- [v4 → v5 迁移](https://tradingview.github.io/lightweight-charts/docs/migrations/from-v4-to-v5)
- [Panes](https://tradingview.github.io/lightweight-charts/docs/panes)
- [Time zones](https://tradingview.github.io/lightweight-charts/docs/time-zones)
- [Time scale](https://tradingview.github.io/lightweight-charts/docs/time-scale)
- [Release notes 5.3](https://tradingview.github.io/lightweight-charts/docs/release-notes)
- [Panes 示例](https://tradingview.github.io/lightweight-charts/examples/panes/multiple-panes)
- [时区示例](https://tradingview.github.io/lightweight-charts/examples/time-scale/time-zones)
- [双图十字光标同步](https://tradingview.github.io/lightweight-charts/examples/crosshair/sync-crosshairs)
- [无限历史加载](https://tradingview.github.io/lightweight-charts/examples/data/infinite-history)
- [价格与成交量](https://tradingview.github.io/lightweight-charts/examples/price-scales/price-and-volume)

社区经验：

- [Lightweight Charts 日 K 日期差一天（阿里云开发者社区）](https://developer.aliyun.com/article/1771278)
- [K 线时间戳对齐与数据层实践（TickDB）](https://tickdb.ai/blog/general/building-a-tradingview-style-market-data-system-a-comprehensive-guide-from-chart-mumfk4j4)
- [v5 API 常见脚注与最佳实践（Tessl skill 摘要）](https://tessl.io/registry/skills/github/tradingview/lightweight-charts/lightweight-charts)
