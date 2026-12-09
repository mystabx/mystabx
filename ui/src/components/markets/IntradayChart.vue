<script setup lang="ts">
import {
  BaselineSeries,
  HistogramSeries,
  LineSeries,
  createChart,
  type IChartApi,
  type ISeriesApi,
  type IPriceLine,
  type LogicalRange,
} from "lightweight-charts";
import { computed, onBeforeUnmount, onMounted, ref, shallowRef, watch } from "vue";
import type { Tick } from "../../api/types";
import { useBarFeed } from "../../composables/market/useBarFeed";
import { useTheme } from "../../composables/useTheme";
import { formatPrice } from "../../lib/format";
import { liveTickChartTime, mapHistoryToIntraday } from "../../lib/chart/mapBars";
import {
  CHART_DOWN,
  CHART_DOWN_VOL,
  CHART_UP,
  CHART_UP_VOL,
  CHART_WARN,
  chartColors,
  chartOptionsFor,
} from "../../lib/chart/theme";
import type { IntradayPoint } from "../../lib/chart/types";

const { theme } = useTheme();

const props = withDefaults(
  defineProps<{
    inst: string;
    quote: Tick | null;
    ticks: Tick[];
    /** Session / pre-close baseline for BaselineSeries. */
    preClose?: number | null;
    height?: number;
    pricePrecision?: number;
    minMove?: number;
    maxDataPoints?: number;
    updateIntervalMs?: number;
  }>(),
  {
    preClose: null,
    height: 320,
    pricePrecision: 0,
    minMove: 1,
    maxDataPoints: 20000,
    updateIntervalMs: 50,
  },
);

const emit = defineEmits<{
  crosshairChange: [payload: { tip: string }];
  visibleRangeChange: [range: LogicalRange | null];
  retry: [];
}>();

const host = ref<HTMLDivElement | null>(null);
const chartRef = shallowRef<IChartApi | null>(null);
const priceRef = shallowRef<ISeriesApi<"Baseline"> | null>(null);
const avgRef = shallowRef<ISeriesApi<"Line"> | null>(null);
const volumeRef = shallowRef<ISeriesApi<"Histogram"> | null>(null);

const loading = ref(false);
const error = ref("");
const tip = ref("");
const pointsRef = shallowRef<IntradayPoint[]>([]);

const tickPeriod = computed(() => "tick");
const tickLimit = computed(() => props.maxDataPoints);
const {
  bars: historyBars,
  loading: historyLoading,
  error: historyError,
  reload: reloadHistory,
} = useBarFeed({
  symbol: computed(() => props.inst),
  period: tickPeriod,
  limit: tickLimit,
});
let preCloseLine: IPriceLine | null = null;
let fitted = false;
let liveTimer: ReturnType<typeof setTimeout> | null = null;
let pendingLive = false;
let pageHidden = typeof document !== "undefined" && document.hidden;
let crosshairRaf = 0;

function destroyChart() {
  if (priceRef.value && preCloseLine) {
    try {
      priceRef.value.removePriceLine(preCloseLine);
    } catch {
      /* ignore */
    }
  }
  preCloseLine = null;
  chartRef.value?.remove();
  chartRef.value = null;
  priceRef.value = null;
  avgRef.value = null;
  volumeRef.value = null;
}

function baselinePrice(): number {
  if (props.preClose != null && props.preClose > 0) return props.preClose;
  const q = props.quote;
  if (q?.last != null && Number.isFinite(Number(q.last))) return Number(q.last);
  return 0;
}

function create() {
  if (!host.value) return;
  destroyChart();
  const base = baselinePrice() || 1;
  const skin = chartOptionsFor(theme.value);
  const colors = chartColors(theme.value);
  const chart = createChart(host.value, {
    ...skin,
    height: props.height,
    timeScale: {
      ...skin.timeScale,
      timeVisible: true,
      secondsVisible: true,
    },
  });
  chartRef.value = chart;

  const price = chart.addSeries(BaselineSeries, {
    baseValue: { type: "price", price: base },
    topLineColor: CHART_UP,
    topFillColor1: "rgba(242,54,69,.28)",
    topFillColor2: "rgba(242,54,69,.02)",
    bottomLineColor: CHART_DOWN,
    bottomFillColor1: "rgba(8,153,129,.02)",
    bottomFillColor2: "rgba(8,153,129,.28)",
    priceLineVisible: false,
    priceFormat: {
      type: "price",
      precision: props.pricePrecision,
      minMove: props.minMove,
    },
  });
  priceRef.value = price;

  const avg = chart.addSeries(LineSeries, {
    color: CHART_WARN,
    lineWidth: 1,
    priceLineVisible: false,
    lastValueVisible: false,
    crosshairMarkerVisible: false,
  });
  avgRef.value = avg;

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
  chart.panes()[1]?.setHeight(70);
  chart.panes()[0]?.setHeight(Math.max(160, props.height - 90));

  if (props.preClose != null && props.preClose > 0) {
    preCloseLine = price.createPriceLine({
      price: props.preClose,
      color: colors.preCloseLine,
      lineWidth: 1,
      lineStyle: 2,
      axisLabelVisible: true,
      title: "昨收",
    });
  }

  chart.subscribeCrosshairMove((param) => {
    if (crosshairRaf) cancelAnimationFrame(crosshairRaf);
    crosshairRaf = requestAnimationFrame(() => {
      crosshairRaf = 0;
      if (!param.time || !priceRef.value) {
        tip.value = "";
        emit("crosshairChange", { tip: "" });
        return;
      }
      const p = param.seriesData.get(priceRef.value) as
        | { value?: number }
        | undefined;
      const a = avgRef.value
        ? (param.seriesData.get(avgRef.value) as { value?: number } | undefined)
        : undefined;
      if (p?.value == null) {
        tip.value = "";
        emit("crosshairChange", { tip: "" });
        return;
      }
      const next = `价 ${formatPrice(p.value, props.pricePrecision || undefined)}${
        a?.value != null
          ? `  均 ${formatPrice(a.value, props.pricePrecision || undefined)}`
          : ""
      }`;
      tip.value = next;
      emit("crosshairChange", { tip: next });
    });
  });

  chart.timeScale().subscribeVisibleLogicalRangeChange((range) => {
    emit("visibleRangeChange", range);
  });
}

function applyPoints(points: IntradayPoint[], base?: number) {
  const capped =
    points.length > props.maxDataPoints
      ? points.slice(points.length - props.maxDataPoints)
      : points;
  pointsRef.value = capped;
  const price = priceRef.value;
  const avg = avgRef.value;
  const volume = volumeRef.value;
  if (!price || !avg || !volume) return;

  if (base != null && base > 0) {
    price.applyOptions({ baseValue: { type: "price", price: base } });
  }

  price.setData(capped.map((p) => ({ time: p.time, value: p.price })));
  avg.setData(capped.map((p) => ({ time: p.time, value: p.avgPrice })));
  volume.setData(
    capped.map((p) => ({
      time: p.time,
      value: p.volume,
      color: p.price >= (base ?? p.avgPrice) ? CHART_UP_VOL : CHART_DOWN_VOL,
    })),
  );

  if (!fitted) {
    chartRef.value?.timeScale().fitContent();
    fitted = true;
  }
}

function paintHistory() {
  fitted = false;
  const points = mapHistoryToIntraday(historyBars.value);
  const base =
    props.preClose != null && props.preClose > 0
      ? props.preClose
      : points[0]?.price ?? baselinePrice();
  applyPoints(points, base);
}

function onRetry() {
  emit("retry");
  void reloadHistory();
}

function applyLiveTick() {
  if (pageHidden) return;
  const price = priceRef.value;
  const avg = avgRef.value;
  const volume = volumeRef.value;
  if (!price || !avg || !volume) return;
  const last = props.quote?.last;
  if (last == null || !Number.isFinite(Number(last))) return;
  const px = Number(last);
  const time = liveTickChartTime(props.quote?.ts);
  const pts = pointsRef.value;
  const prev = pts[pts.length - 1];
  if (prev && time < prev.time) return;

  let avgPrice = px;
  if (prev) {
    avgPrice = prev.avgPrice;
  }
  price.update({ time, value: px });
  avg.update({ time, value: avgPrice });
  volume.update({
    time,
    value: 0,
    color: px >= (props.preClose ?? avgPrice) ? CHART_UP_VOL : CHART_DOWN_VOL,
  });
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
  refresh: reloadHistory,
});

watch(historyLoading, (v) => {
  loading.value = v;
});
watch(historyError, (v) => {
  error.value = v || (v === "" ? "" : v);
  if (!v && historyBars.value.length === 0 && !historyLoading.value) {
    /* empty is a valid gap, not an error string */
  }
});
watch(historyBars, () => {
  paintHistory();
});

onMounted(() => {
  create();
  paintHistory();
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
  if (crosshairRaf) cancelAnimationFrame(crosshairRaf);
  crosshairRaf = 0;
  destroyChart();
});

watch(
  () => [props.inst, props.height] as const,
  () => {
    create();
    paintHistory();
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
      timeVisible: true,
      secondsVisible: true,
    },
  });
  const v = props.preClose;
  if (v != null && v > 0 && priceRef.value) {
    if (preCloseLine) {
      try {
        priceRef.value.removePriceLine(preCloseLine);
      } catch {
        /* ignore */
      }
    }
    preCloseLine = priceRef.value.createPriceLine({
      price: v,
      color: chartColors(mode).preCloseLine,
      lineWidth: 1,
      lineStyle: 2,
      axisLabelVisible: true,
      title: "昨收",
    });
  }
});

watch(
  () => props.preClose,
  (v) => {
    if (v != null && v > 0 && priceRef.value) {
      priceRef.value.applyOptions({ baseValue: { type: "price", price: v } });
      if (preCloseLine) {
        try {
          priceRef.value.removePriceLine(preCloseLine);
        } catch {
          /* ignore */
        }
      }
      preCloseLine = priceRef.value.createPriceLine({
        price: v,
        color: chartColors(theme.value).preCloseLine,
        lineWidth: 1,
        lineStyle: 2,
        axisLabelVisible: true,
        title: "昨收",
      });
    }
  },
);

watch(
  () => props.quote?.last,
  () => scheduleLiveTick(),
);
</script>

<template>
  <div class="ic" :style="{ minHeight: `${height}px` }">
    <div
      ref="host"
      class="chart-host"
      :style="{ height: `${height}px` }"
      role="img"
      :aria-label="`${inst || '合约'} 分时`"
    />
    <div class="ic-overlay" aria-live="polite">
      <span v-if="tip" class="ic-tip">{{ tip }}</span>
      <span v-else-if="loading" class="ic-status">加载分时…</span>
      <template v-else-if="error">
        <span class="ic-status err">{{ error }}</span>
        <button
          type="button"
          class="ic-retry"
          aria-label="重试加载分时"
          @click="onRetry"
        >
          重试
        </button>
      </template>
      <span v-else-if="!pointsRef.length" class="ic-status">暂无分时数据</span>
      <span v-else class="ic-legend">
        <span class="price">分时</span>
        <span class="avg">均价</span>
      </span>
    </div>
  </div>
</template>

<style scoped>
.ic {
  contain: layout paint;
  position: relative;
  display: flex;
  flex-direction: column;
  min-height: 0;
  flex: 1;
  border: 1px solid color-mix(in srgb, var(--rule) 75%, transparent);
  background: var(--surface);
  overflow: hidden;
}

.chart-host {
  position: relative;
  width: 100%;
}

.ic-overlay {
  position: absolute;
  left: 8px;
  top: 6px;
  display: flex;
  gap: 10px;
  align-items: center;
  font-size: 10.5px;
  font-weight: 650;
  pointer-events: none;
  z-index: 2;
}

.ic-tip {
  font-family: var(--font-code);
  color: var(--ink);
}

.ic-status {
  color: var(--muted);
}

.ic-status.err {
  color: var(--warn);
}

.ic-retry {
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

.ic-retry:focus-visible {
  outline: 2px solid var(--accent);
  outline-offset: 1px;
}

.ic-legend .price {
  color: var(--mx-up);
}

.ic-legend .avg {
  color: var(--mx-warn);
}
</style>
