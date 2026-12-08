<script setup lang="ts">
import { computed } from "vue";
import type { Tick } from "../../api/types";
import {
  TIMEFRAMES,
  aggregateBars,
  mergeLiveBars,
  seedBars,
  sma,
  timeframeMs,
  type TimeframeId,
} from "./chartBars";
import { formatPrice } from "./format";

const props = defineProps<{
  inst: string;
  quote: Tick | null;
  ticks: Tick[];
  /** Recent last prices for selected inst (chronological). */
  priceSeries: number[];
  timeframe: TimeframeId;
}>();

const emit = defineEmits<{
  "update:timeframe": [id: TimeframeId];
}>();

const chartModel = computed(() => {
  const bucket = timeframeMs(props.timeframe);
  const points: { t: number; p: number; v?: number }[] = [];

  for (const t of [...props.ticks].reverse()) {
    const p = t.last;
    if (p == null || !Number.isFinite(p)) continue;
    const ts = t.ts ? Date.parse(t.ts) : NaN;
    points.push({
      t: Number.isFinite(ts) ? ts : Date.now(),
      p: Number(p),
      v: 1,
    });
  }

  // Fold rolling price series when tape is thin.
  if (points.length < 8 && props.priceSeries.length) {
    const base = Date.now() - props.priceSeries.length * Math.min(bucket, 3000);
    props.priceSeries.forEach((p, i) => {
      if (!Number.isFinite(p)) return;
      points.push({ t: base + i * Math.min(bucket, 3000), p, v: 1 });
    });
  }

  if (props.quote?.last != null) {
    points.push({
      t: Date.now(),
      p: Number(props.quote.last),
      v: 1,
    });
  }

  const live = aggregateBars(points, bucket, 52);
  const anchor = props.quote?.last ?? live[live.length - 1]?.c ?? null;
  const seeded =
    anchor != null
      ? seedBars(Number(anchor), 40, bucket, `${props.inst}:${props.timeframe}`)
      : [];
  return mergeLiveBars(live, seeded, 8);
});

const layout = computed(() => {
  const { bars, fromTicks } = chartModel.value;
  const W = 640;
  const H = 320;
  const padL = 8;
  const padR = 52;
  const padT = 12;
  const candleH = 210;
  const gap = 8;
  const volH = 56;
  const volTop = padT + candleH + gap;

  if (!bars.length) {
    return {
      W,
      H,
      fromTicks,
      bars,
      candles: [] as string[],
      wicks: [] as string[],
      ma5: "",
      ma10: "",
      ma20: "",
      vols: [] as { x: number; y: number; w: number; h: number; up: boolean }[],
      yTicks: [] as { y: number; label: string }[],
      grid: [] as number[],
      lastY: null as number | null,
      lastLabel: "—",
    };
  }

  const highs = bars.map((b) => b.h);
  const lows = bars.map((b) => b.l);
  let min = Math.min(...lows);
  let max = Math.max(...highs);
  const pad = (max - min) * 0.08 || max * 0.002 || 1;
  min -= pad;
  max += pad;
  const span = max - min || 1;
  const plotW = W - padL - padR;
  const slot = plotW / bars.length;
  const bodyW = Math.max(2, slot * 0.62);

  const yOf = (p: number) => padT + ((max - p) / span) * candleH;

  const closes = bars.map((b) => b.c);
  const ma5v = sma(closes, 5);
  const ma10v = sma(closes, 10);
  const ma20v = sma(closes, 20);

  const linePath = (series: (number | null)[]) => {
    let d = "";
    series.forEach((v, i) => {
      if (v == null) return;
      const x = padL + i * slot + slot / 2;
      const y = yOf(v);
      d += d ? ` L${x.toFixed(1)} ${y.toFixed(1)}` : `M${x.toFixed(1)} ${y.toFixed(1)}`;
    });
    return d;
  };

  const candles: string[] = [];
  const wicks: string[] = [];
  const vols: { x: number; y: number; w: number; h: number; up: boolean }[] = [];
  const maxV = Math.max(...bars.map((b) => b.v), 1);

  bars.forEach((b, i) => {
    const cx = padL + i * slot + slot / 2;
    const yO = yOf(b.o);
    const yC = yOf(b.c);
    const yH = yOf(b.h);
    const yL = yOf(b.l);
    const top = Math.min(yO, yC);
    const bot = Math.max(yO, yC);
    const bh = Math.max(1.2, bot - top);
    candles.push(
      `M${(cx - bodyW / 2).toFixed(1)} ${top.toFixed(1)} h${bodyW.toFixed(1)} v${bh.toFixed(1)} h${(-bodyW).toFixed(1)} Z`,
    );
    wicks.push(`M${cx.toFixed(1)} ${yH.toFixed(1)} L${cx.toFixed(1)} ${yL.toFixed(1)}`);
    const vh = Math.max(2, (b.v / maxV) * volH);
    vols.push({
      x: cx - bodyW / 2,
      y: volTop + volH - vh,
      w: bodyW,
      h: vh,
      up: b.c >= b.o,
    });
  });

  const grid: number[] = [];
  const yTicks: { y: number; label: string }[] = [];
  for (let i = 0; i <= 4; i++) {
    const p = max - (span * i) / 4;
    const y = yOf(p);
    grid.push(y);
    yTicks.push({ y, label: formatPrice(p) });
  }

  const last = bars[bars.length - 1];
  return {
    W,
    H,
    fromTicks,
    candles,
    wicks,
    ma5: linePath(ma5v),
    ma10: linePath(ma10v),
    ma20: linePath(ma20v),
    vols,
    yTicks,
    grid,
    lastY: last ? yOf(last.c) : null,
    lastLabel: last ? formatPrice(last.c) : "—",
    bars,
  };
});
</script>

<template>
  <div class="pc">
    <div class="pc-tf" role="tablist" aria-label="周期">
      <button
        v-for="tf in TIMEFRAMES"
        :key="tf.id"
        type="button"
        role="tab"
        class="pc-chip"
        :class="{ active: timeframe === tf.id }"
        :aria-selected="timeframe === tf.id"
        @click="emit('update:timeframe', tf.id)"
      >
        {{ tf.label }}
      </button>
    </div>

    <div class="pc-stage" role="img" :aria-label="`${inst || '合约'} K 线`">
      <svg
        class="pc-svg"
        :viewBox="`0 0 ${layout.W} ${layout.H}`"
        preserveAspectRatio="none"
      >
        <line
          v-for="(gy, i) in layout.grid"
          :key="`g-${i}`"
          :x1="8"
          :x2="layout.W - 52"
          :y1="gy"
          :y2="gy"
          class="pc-grid"
        />
        <path
          v-for="(w, i) in layout.wicks"
          :key="`w-${i}`"
          :d="w"
          class="pc-wick"
          :class="layout.bars[i]?.c >= layout.bars[i]?.o ? 'up' : 'down'"
        />
        <path
          v-for="(c, i) in layout.candles"
          :key="`c-${i}`"
          :d="c"
          class="pc-candle"
          :class="layout.bars[i]?.c >= layout.bars[i]?.o ? 'up' : 'down'"
        />
        <path v-if="layout.ma5" :d="layout.ma5" class="pc-ma ma5" />
        <path v-if="layout.ma10" :d="layout.ma10" class="pc-ma ma10" />
        <path v-if="layout.ma20" :d="layout.ma20" class="pc-ma ma20" />
        <rect
          v-for="(v, i) in layout.vols"
          :key="`v-${i}`"
          :x="v.x"
          :y="v.y"
          :width="v.w"
          :height="v.h"
          class="pc-vol"
          :class="v.up ? 'up' : 'down'"
        />
        <line
          v-if="layout.lastY != null"
          :x1="8"
          :x2="layout.W - 52"
          :y1="layout.lastY"
          :y2="layout.lastY"
          class="pc-last-line"
        />
        <text
          v-for="(yt, i) in layout.yTicks"
          :key="`yt-${i}`"
          :x="layout.W - 48"
          :y="yt.y + 3"
          class="pc-ylabel"
        >
          {{ yt.label }}
        </text>
        <text
          v-if="layout.lastY != null"
          :x="layout.W - 48"
          :y="layout.lastY + 3"
          class="pc-ylast"
        >
          {{ layout.lastLabel }}
        </text>
      </svg>

      <div class="pc-legend">
        <span class="ma5">MA5</span>
        <span class="ma10">MA10</span>
        <span class="ma20">MA20</span>
        <span class="pc-src">
          {{ layout.fromTicks ? "tick 聚合" : "示意 · 历史 bar 待接入" }}
        </span>
      </div>
    </div>
  </div>
</template>

<style scoped>
.pc {
  display: flex;
  flex-direction: column;
  gap: 6px;
  min-height: 0;
  flex: 1;
}

.pc-tf {
  display: flex;
  flex-wrap: wrap;
  gap: 4px;
}

.pc-chip {
  border: 1px solid transparent;
  background: transparent;
  color: var(--muted);
  border-radius: 4px;
  padding: 2px 8px;
  font-size: 11.5px;
  font-weight: 650;
  cursor: pointer;
  font-family: var(--font-ui);
}

.pc-chip:hover {
  color: var(--ink);
  background: color-mix(in srgb, var(--surface-2) 80%, transparent);
}

.pc-chip.active {
  color: var(--accent);
  background: var(--accent-soft);
  border-color: color-mix(in srgb, var(--accent) 35%, var(--rule));
}

.pc-stage {
  position: relative;
  flex: 1;
  min-height: 240px;
  border: 1px solid color-mix(in srgb, var(--rule) 80%, transparent);
  border-radius: var(--r-sm);
  background:
    linear-gradient(
      180deg,
      color-mix(in srgb, var(--surface-2) 55%, transparent),
      transparent 40%
    ),
    var(--sunken);
  overflow: hidden;
}

.pc-svg {
  display: block;
  width: 100%;
  height: 100%;
  min-height: 260px;
}

.pc-grid {
  stroke: color-mix(in srgb, var(--rule) 70%, transparent);
  stroke-width: 1;
  stroke-dasharray: 3 4;
}

.pc-wick {
  fill: none;
  stroke-width: 1;
}

.pc-wick.up,
.pc-candle.up {
  stroke: var(--down);
  fill: var(--down);
}

.pc-wick.down,
.pc-candle.down {
  stroke: var(--up);
  fill: var(--up);
}

.pc-candle.up {
  fill-opacity: 0.92;
}

.pc-candle.down {
  fill-opacity: 0.85;
}

.pc-ma {
  fill: none;
  stroke-width: 1.2;
  stroke-linejoin: round;
  opacity: 0.9;
}

.pc-ma.ma5 {
  stroke: #e879a9;
}

.pc-ma.ma10 {
  stroke: #5b9cff;
}

.pc-ma.ma20 {
  stroke: #e8c547;
}

.pc-vol {
  opacity: 0.55;
}

.pc-vol.up {
  fill: var(--down);
}

.pc-vol.down {
  fill: var(--up);
}

.pc-last-line {
  stroke: color-mix(in srgb, var(--accent) 55%, var(--rule));
  stroke-width: 1;
  stroke-dasharray: 4 3;
}

.pc-ylabel {
  fill: var(--faint);
  font-size: 10px;
  font-family: var(--font-code);
}

.pc-ylast {
  fill: var(--accent);
  font-size: 10px;
  font-weight: 700;
  font-family: var(--font-code);
}

.pc-legend {
  position: absolute;
  left: 8px;
  top: 6px;
  display: flex;
  gap: 10px;
  align-items: center;
  font-size: 10.5px;
  font-weight: 650;
  pointer-events: none;
}

.pc-legend .ma5 {
  color: #e879a9;
}

.pc-legend .ma10 {
  color: #5b9cff;
}

.pc-legend .ma20 {
  color: #e8c547;
}

.pc-src {
  color: var(--faint);
  font-weight: 550;
  margin-left: 4px;
}
</style>
