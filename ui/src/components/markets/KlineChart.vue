<script setup lang="ts">
import {
  CandlestickSeries,
  HistogramSeries,
  LineSeries,
  createChart,
  type IChartApi,
  type ISeriesApi,
  type LogicalRange,
  type UTCTimestamp,
} from "lightweight-charts";
import { computed, onBeforeUnmount, onMounted, ref, shallowRef, watch } from "vue";
import { fetchMdHistory } from "../../api/market";
import type { Tick } from "../../api/types";
import { useTheme } from "../../composables/useTheme";
import { formatPrice } from "../../lib/format";
import { macdFromBars } from "../../lib/chart/macd";
import { mapHistoryToBars, liveTickChartTime } from "../../lib/chart/mapBars";
import {
  CHART_ACCENT,
  CHART_DOWN_VOL,
  CHART_UP_VOL,
  CHART_WARN,
  candleColors,
  chartOptionsFor,
} from "../../lib/chart/theme";
import type { BarData } from "../../lib/chart/types";
import { upsertBar } from "../../lib/chart/upsert";
import { timeframeMs, type TimeframeId } from "../../lib/chart/timeframes";

const { theme } = useTheme();

const props = withDefaults(
  defineProps<{
    inst: string;
    quote: Tick | null;
    ticks: Tick[];
    timeframe: TimeframeId;
    /** Include MACD pane (watchlist lower chart). */
    showMacd?: boolean;
    /** Host height in px. */
    height?: number;
    pricePrecision?: number;
    minMove?: number;
    /** Cap for a single setData (§6.6). */
    maxDataPoints?: number;
    /** Aggregate live updates within this window (ms). */
    updateIntervalMs?: number;
    /** Enable LWC timeScale conflation for large series. */
    conflation?: boolean;
  }>(),
  {
    showMacd: true,
    height: 540,
    pricePrecision: 0,
    minMove: 1,
    maxDataPoints: 20000,
    updateIntervalMs: 50,
    conflation: false,
  },
);

const emit = defineEmits<{
  crosshairChange: [payload: { tip: string }];
  visibleRangeChange: [range: LogicalRange | null];
  retry: [];
}>();

const host = ref<HTMLDivElement | null>(null);
const chartRef = shallowRef<IChartApi | null>(null);
const candleRef = shallowRef<ISeriesApi<"Candlestick"> | null>(null);
const volumeRef = shallowRef<ISeriesApi<"Histogram"> | null>(null);
const macdHistRef = shallowRef<ISeriesApi<"Histogram"> | null>(null);
const difRef = shallowRef<ISeriesApi<"Line"> | null>(null);
const deaRef = shallowRef<ISeriesApi<"Line"> | null>(null);

const loading = ref(false);
const error = ref("");
const source = ref("");
const ohlcTip = ref("");
const barsRef = shallowRef<BarData[]>([]);

let abort: AbortController | null = null;
let fitted = false;
let liveTimer: ReturnType<typeof setTimeout> | null = null;
let pendingLive = false;
let pageHidden = typeof document !== "undefined" && document.hidden;
let crosshairRaf = 0;
let resizeTimer: ReturnType<typeof setTimeout> | null = null;
let resizeObserver: ResizeObserver | null = null;

const isDaily = computed(() => props.timeframe === "1d");
const periodParam = computed(() =>
  props.timeframe === "tick" ? "1m" : props.timeframe,
);

function priceFormat() {
  return {
    type: "price" as const,
    precision: props.pricePrecision,
    minMove: props.minMove,
  };
}

function destroyChart() {
  if (crosshairRaf) cancelAnimationFrame(crosshairRaf);
  crosshairRaf = 0;
  if (resizeTimer) clearTimeout(resizeTimer);
  resizeTimer = null;
  resizeObserver?.disconnect();
  resizeObserver = null;
  chartRef.value?.remove();
  chartRef.value = null;
  candleRef.value = null;
  volumeRef.value = null;
  macdHistRef.value = null;
  difRef.value = null;
  deaRef.value = null;
}

function useConflation() {
  return props.conflation || props.timeframe === "1m";
}

function create() {
  if (!host.value) return;
  destroyChart();
  const conflate = useConflation();
  const skin = chartOptionsFor(theme.value);
  const chart = createChart(host.value, {
    ...skin,
    height: props.height,
    timeScale: {
      ...skin.timeScale,
      timeVisible: !isDaily.value,
      enableConflation: conflate,
      precomputeConflationOnInit: conflate,
    },
  });
  chartRef.value = chart;

  const candle = chart.addSeries(CandlestickSeries, {
    ...candleColors(),
    priceFormat: priceFormat(),
  });
  candleRef.value = candle;

  const volume = chart.addSeries(
    HistogramSeries,
    {
      priceFormat: { type: "volume" },
      priceLineVisible: false,
      lastValueVisible: false,
    },
    1,
  );
  volumeRef.value = volume;

  if (props.showMacd) {
    const macdHist = chart.addSeries(
      HistogramSeries,
      { priceLineVisible: false, lastValueVisible: false },
      2,
    );
    const dif = chart.addSeries(
      LineSeries,
      {
        color: CHART_WARN,
        lineWidth: 1,
        priceLineVisible: false,
        lastValueVisible: false,
      },
      2,
    );
    const dea = chart.addSeries(
      LineSeries,
      {
        color: CHART_ACCENT,
        lineWidth: 1,
        priceLineVisible: false,
        lastValueVisible: false,
      },
      2,
    );
    macdHistRef.value = macdHist;
    difRef.value = dif;
    deaRef.value = dea;
    const panes = chart.panes();
    panes[1]?.setHeight(80);
    panes[2]?.setHeight(100);
    panes[0]?.setHeight(Math.max(180, props.height - 200));
  } else {
    chart.panes()[1]?.setHeight(90);
    chart.panes()[0]?.setHeight(Math.max(200, props.height - 110));
  }

  chart.subscribeCrosshairMove((param) => {
    if (crosshairRaf) cancelAnimationFrame(crosshairRaf);
    crosshairRaf = requestAnimationFrame(() => {
      crosshairRaf = 0;
      if (!param.time || !candleRef.value) {
        ohlcTip.value = "";
        emit("crosshairChange", { tip: "" });
        return;
      }
      const d = param.seriesData.get(candleRef.value) as
        | { open: number; high: number; low: number; close: number }
        | undefined;
      if (!d) {
        ohlcTip.value = "";
        emit("crosshairChange", { tip: "" });
        return;
      }
      const vol = volumeRef.value
        ? (param.seriesData.get(volumeRef.value) as
            | { value?: number }
            | undefined)
        : undefined;
      const tip = `O ${formatPrice(d.open, props.pricePrecision || undefined)}  H ${formatPrice(d.high, props.pricePrecision || undefined)}  L ${formatPrice(d.low, props.pricePrecision || undefined)}  C ${formatPrice(d.close, props.pricePrecision || undefined)}${
        vol?.value != null ? `  V ${vol.value}` : ""
      }`;
      ohlcTip.value = tip;
      emit("crosshairChange", { tip });
    });
  });

  chart.timeScale().subscribeVisibleLogicalRangeChange((range) => {
    emit("visibleRangeChange", range);
  });

  if (typeof ResizeObserver !== "undefined" && host.value) {
    resizeObserver?.disconnect();
    resizeObserver = new ResizeObserver(() => {
      if (resizeTimer) clearTimeout(resizeTimer);
      resizeTimer = setTimeout(() => {
        resizeTimer = null;
        chartRef.value?.applyOptions({ height: props.height });
      }, 100);
    });
    resizeObserver.observe(host.value);
  }
}

function applyBars(bars: BarData[]) {
  const capped =
    bars.length > props.maxDataPoints
      ? bars.slice(bars.length - props.maxDataPoints)
      : bars;
  barsRef.value = capped;
  const candle = candleRef.value;
  const volume = volumeRef.value;
  if (!candle || !volume) return;

  if (typeof performance !== "undefined" && performance.mark) {
    performance.mark("kline-setdata-start");
  }

  candle.setData(
    capped.map((b) => ({
      time: b.time,
      open: b.open,
      high: b.high,
      low: b.low,
      close: b.close,
    })),
  );
  volume.setData(
    capped.map((b) => ({
      time: b.time,
      value: b.volume,
      color: b.close >= b.open ? CHART_UP_VOL : CHART_DOWN_VOL,
    })),
  );

  if (props.showMacd && macdHistRef.value && difRef.value && deaRef.value) {
    const macd = macdFromBars(capped);
    macdHistRef.value.setData(
      macd
        .filter((p) => p.hist != null)
        .map((p) => ({
          time: p.time,
          value: p.hist as number,
          color:
            (p.hist as number) >= 0 ? CHART_UP_VOL : CHART_DOWN_VOL,
        })),
    );
    difRef.value.setData(
      macd
        .filter((p) => p.dif != null)
        .map((p) => ({ time: p.time, value: p.dif as number })),
    );
    deaRef.value.setData(
      macd
        .filter((p) => p.dea != null)
        .map((p) => ({ time: p.time, value: p.dea as number })),
    );
  }

  if (!fitted) {
    chartRef.value?.timeScale().fitContent();
    fitted = true;
  }

  if (typeof performance !== "undefined" && performance.mark) {
    performance.mark("kline-setdata-end");
    try {
      performance.measure(
        "kline-setdata",
        "kline-setdata-start",
        "kline-setdata-end",
      );
    } catch {
      /* ignore */
    }
  }
}

async function loadHistory() {
  if (!props.inst || props.timeframe === "tick") return;
  abort?.abort();
  abort = new AbortController();
  loading.value = true;
  error.value = "";
  fitted = false;
  try {
    const res = await fetchMdHistory({
      symbol: props.inst,
      period: periodParam.value,
      limit:
        props.timeframe === "1m"
          ? props.maxDataPoints
          : Math.min(5000, props.maxDataPoints),
      signal: abort.signal,
    });
    if (!res) {
      if (!abort.signal.aborted) error.value = "历史加载失败";
      return;
    }
    if (res.error && !res.bars?.length) {
      error.value = res.error;
      applyBars([]);
      return;
    }
    source.value = res.source || "";
    applyBars(mapHistoryToBars(res.bars || [], periodParam.value));
  } finally {
    loading.value = false;
  }
}

function onRetry() {
  emit("retry");
  void loadHistory();
}

/** Merge live quote into last minute bar (non-daily); coalesced by updateIntervalMs. */
function applyLiveTick() {
  if (pageHidden || isDaily.value || props.timeframe === "tick") return;
  const candle = candleRef.value;
  const volume = volumeRef.value;
  if (!candle || !volume) return;
  const last = props.quote?.last;
  if (last == null || !Number.isFinite(Number(last))) return;
  const px = Number(last);
  const periodMs = timeframeMs(props.timeframe);
  const chartTs = liveTickChartTime(props.quote?.ts);
  // chartTs is already CN-shifted; bucket in chart-time domain.
  const bucket =
    Math.floor(Number(chartTs) / (periodMs / 1000)) * (periodMs / 1000);
  const time = bucket as UTCTimestamp;

  const data = candle.data();
  const prev = data[data.length - 1];
  const prevTime =
    prev && typeof prev.time === "number" ? prev.time : null;

  if (prevTime != null && prevTime === time && "close" in prev) {
    const bar = {
      time,
      open: prev.open,
      high: Math.max(prev.high, px),
      low: Math.min(prev.low, px),
      close: px,
    };
    upsertBar(candle, bar);
    const up = bar.close >= bar.open;
    volume.update({
      time,
      value:
        (volume.data().at(-1) as { value?: number } | undefined)?.value ?? 0,
      color: up ? CHART_UP_VOL : CHART_DOWN_VOL,
    });
  } else if (prevTime == null || time > prevTime) {
    upsertBar(candle, {
      time,
      open: px,
      high: px,
      low: px,
      close: px,
    });
    volume.update({
      time,
      value: 0,
      color: CHART_UP_VOL,
    });
  }
}

function scheduleLiveTick() {
  if (pageHidden) {
    pendingLive = true;
    return;
  }
  pendingLive = true;
  if (liveTimer != null) return;
  liveTimer = setTimeout(() => {
    liveTimer = null;
    if (!pendingLive) return;
    pendingLive = false;
    applyLiveTick();
  }, props.updateIntervalMs);
}

function onVisibility() {
  pageHidden = document.hidden;
  if (!pageHidden && pendingLive) {
    pendingLive = false;
    applyLiveTick();
  }
}

defineExpose({
  refresh: loadHistory,
});

onMounted(() => {
  create();
  void loadHistory();
  if (typeof document !== "undefined") {
    document.addEventListener("visibilitychange", onVisibility);
  }
});

onBeforeUnmount(() => {
  if (typeof document !== "undefined") {
    document.removeEventListener("visibilitychange", onVisibility);
  }
  if (liveTimer) clearTimeout(liveTimer);
  liveTimer = null;
  abort?.abort();
  destroyChart();
});

watch(
  () =>
    [
      props.inst,
      props.timeframe,
      props.showMacd,
      props.height,
      props.conflation,
    ] as const,
  () => {
    create();
    void loadHistory();
  },
);

watch(theme, (mode) => {
  const skin = chartOptionsFor(mode);
  chartRef.value?.applyOptions({
    layout: skin.layout,
    grid: skin.grid,
    rightPriceScale: skin.rightPriceScale,
    timeScale: {
      ...skin.timeScale,
      timeVisible: !isDaily.value,
      enableConflation: useConflation(),
      precomputeConflationOnInit: useConflation(),
    },
  });
});

watch(
  () => props.quote?.last,
  () => scheduleLiveTick(),
);
</script>

<template>
  <div class="kc" :style="{ minHeight: `${height}px` }">
    <div
      ref="host"
      class="chart-host"
      :style="{ height: `${height}px` }"
      role="img"
      :aria-label="`${inst || '合约'} K 线`"
    />
    <div class="kc-overlay" aria-live="polite">
      <span v-if="ohlcTip" class="kc-ohlc">{{ ohlcTip }}</span>
      <span v-else-if="loading" class="kc-status">加载历史…</span>
      <template v-else-if="error">
        <span class="kc-status err">{{ error }}</span>
        <button
          type="button"
          class="kc-retry"
          aria-label="重试加载 K 线"
          @click="onRetry"
        >
          重试
        </button>
      </template>
      <span v-else-if="!barsRef.length" class="kc-status">暂无历史 K 线</span>
      <span v-else-if="source" class="kc-src">{{ source }}</span>
    </div>
  </div>
</template>

<style scoped>
.kc {
  position: relative;
  display: flex;
  flex-direction: column;
  min-height: 0;
  flex: 1;
  border: 1px solid color-mix(in srgb, var(--rule) 75%, transparent);
  background: var(--surface);
  overflow: hidden;
  contain: layout paint;
}

.chart-host {
  position: relative;
  width: 100%;
}

.kc-overlay {
  position: absolute;
  left: 8px;
  top: 6px;
  display: flex;
  gap: 8px;
  align-items: center;
  font-size: 10.5px;
  font-weight: 650;
  pointer-events: none;
  z-index: 2;
  font-family: var(--font-code);
}

.kc-ohlc {
  color: var(--ink);
}

.kc-status {
  color: var(--muted);
}

.kc-status.err {
  color: var(--warn);
}

.kc-retry {
  pointer-events: auto;
  appearance: none;
  border: 1px solid var(--rule);
  background: var(--surface);
  color: var(--ink);
  border-radius: 4px;
  padding: 1px 8px;
  font: inherit;
  font-size: 10.5px;
  font-weight: 650;
  cursor: pointer;
}

.kc-retry:focus-visible {
  outline: 2px solid var(--accent);
  outline-offset: 1px;
}

.kc-src {
  color: var(--faint);
  font-weight: 550;
}
</style>
