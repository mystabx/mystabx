<script setup lang="ts">
/**
 * 自选右侧副图：MACD / VOL / RSI（示意聚合 bar）。
 */
import { computed } from "vue";
import type { Tick } from "../../api/types";
import {
  aggregateBars,
  computeMacd,
  computeRsi,
  mergeLiveBars,
  seedBars,
  timeframeMs,
  type IndicatorId,
  type TimeframeId,
} from "./chartBars";
import { formatPrice } from "./format";

const props = withDefaults(
  defineProps<{
    inst: string;
    quote: Tick | null;
    ticks: Tick[];
    priceSeries: number[];
    /** Align bar bucket with K 线面板周期。 */
    timeframe?: TimeframeId;
    indicator?: IndicatorId;
  }>(),
  {
    timeframe: "1d",
    indicator: "macd",
  },
);

const chartModel = computed(() => {
  const tf = props.timeframe === "tick" ? "1d" : props.timeframe;
  const bucket = timeframeMs(tf);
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

  if (points.length < 8 && props.priceSeries.length) {
    const step = Math.min(bucket, 3000);
    const base = Date.now() - props.priceSeries.length * step;
    props.priceSeries.forEach((p, i) => {
      if (!Number.isFinite(p)) return;
      points.push({ t: base + i * step, p, v: 1 });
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
      ? seedBars(Number(anchor), 48, bucket, `${props.inst}:${tf}:ind`)
      : [];
  return mergeLiveBars(live, seeded, 8);
});

const layout = computed(() => {
  const { bars, fromTicks } = chartModel.value;
  const W = 480;
  const H = 140;
  const padL = 4;
  const padR = 8;
  const padT = 18;
  const padB = 6;
  const plotH = H - padT - padB;

  const empty = {
    W,
    H,
    fromTicks,
    zeroY: padT + plotH / 2,
    hist: [] as { x: number; y: number; w: number; h: number; up: boolean }[],
    dif: "",
    dea: "",
    rsi: "",
    vols: [] as { x: number; y: number; w: number; h: number; up: boolean }[],
    mid: "",
    legend: "",
    lastDif: null as number | null,
    lastDea: null as number | null,
    lastHist: null as number | null,
    lastRsi: null as number | null,
  };

  if (!bars.length) return empty;

  const closes = bars.map((b) => b.c);
  const plotW = W - padL - padR;
  const slot = plotW / bars.length;
  const bodyW = Math.max(1.5, slot * 0.55);

  if (props.indicator === "vol") {
    const maxV = Math.max(...bars.map((b) => b.v), 1);
    const vols = bars.map((b, i) => {
      const cx = padL + i * slot + slot / 2;
      const vh = Math.max(2, (b.v / maxV) * plotH);
      return {
        x: cx - bodyW / 2,
        y: padT + plotH - vh,
        w: bodyW,
        h: vh,
        up: b.c >= b.o,
      };
    });
    const last = bars[bars.length - 1];
    return {
      ...empty,
      fromTicks,
      vols,
      legend: `VOL  ${last ? Math.round(last.v) : "—"}`,
    };
  }

  if (props.indicator === "rsi") {
    const rsi = computeRsi(closes, 14);
    let min = 0;
    let max = 100;
    const span = max - min || 1;
    const yOf = (v: number) => padT + ((max - v) / span) * plotH;
    let path = "";
    rsi.forEach((v, i) => {
      if (v == null) return;
      const x = padL + i * slot + slot / 2;
      const y = yOf(v);
      path += path
        ? ` L${x.toFixed(1)} ${y.toFixed(1)}`
        : `M${x.toFixed(1)} ${y.toFixed(1)}`;
    });
    const last = [...rsi].reverse().find((v) => v != null) ?? null;
    return {
      ...empty,
      fromTicks,
      rsi: path,
      mid: `M${padL} ${yOf(50).toFixed(1)} H${W - padR}`,
      legend: `RSI(14)  ${last != null ? last.toFixed(2) : "—"}`,
      lastRsi: last,
    };
  }

  // MACD default
  const macd = computeMacd(closes);
  const vals: number[] = [];
  for (const m of macd) {
    if (m.dif != null) vals.push(m.dif);
    if (m.dea != null) vals.push(m.dea);
    if (m.hist != null) vals.push(m.hist);
  }
  let maxAbs = Math.max(...vals.map((v) => Math.abs(v)), 1e-6);
  maxAbs *= 1.12;
  const yOf = (v: number) => padT + ((maxAbs - v) / (maxAbs * 2)) * plotH;
  const zeroY = yOf(0);

  const hist = macd.map((m, i) => {
    const cx = padL + i * slot + slot / 2;
    if (m.hist == null) {
      return { x: cx - bodyW / 2, y: zeroY, w: bodyW, h: 0, up: true };
    }
    const y = yOf(m.hist);
    const top = Math.min(y, zeroY);
    const bot = Math.max(y, zeroY);
    return {
      x: cx - bodyW / 2,
      y: top,
      w: bodyW,
      h: Math.max(1, bot - top),
      up: m.hist >= 0,
    };
  });

  const linePath = (key: "dif" | "dea") => {
    let d = "";
    macd.forEach((m, i) => {
      const v = m[key];
      if (v == null) return;
      const x = padL + i * slot + slot / 2;
      const y = yOf(v);
      d += d
        ? ` L${x.toFixed(1)} ${y.toFixed(1)}`
        : `M${x.toFixed(1)} ${y.toFixed(1)}`;
    });
    return d;
  };

  const last = [...macd].reverse().find((m) => m.dif != null) ?? null;
  const fmt = (v: number | null) =>
    v == null ? "—" : formatPrice(Number(v.toFixed(2)));

  return {
    ...empty,
    fromTicks,
    zeroY,
    hist,
    dif: linePath("dif"),
    dea: linePath("dea"),
    legend: `MACD(12,26,9) DIF:${fmt(last?.dif ?? null)} DEA:${fmt(last?.dea ?? null)} MACD:${fmt(last?.hist ?? null)}`,
    lastDif: last?.dif ?? null,
    lastDea: last?.dea ?? null,
    lastHist: last?.hist ?? null,
  };
});
</script>

<template>
  <div class="mp">
    <div
      class="mp-stage"
      role="img"
      :aria-label="`${inst || '合约'} ${indicator.toUpperCase()} 副图`"
    >
      <svg
        class="mp-svg"
        :viewBox="`0 0 ${layout.W} ${layout.H}`"
        preserveAspectRatio="none"
      >
        <line
          v-if="indicator === 'macd'"
          :x1="4"
          :x2="layout.W - 8"
          :y1="layout.zeroY"
          :y2="layout.zeroY"
          class="mp-zero"
        />
        <path v-if="indicator === 'rsi' && layout.mid" :d="layout.mid" class="mp-zero" />
        <rect
          v-for="(h, i) in layout.hist"
          v-show="indicator === 'macd' && h.h > 0"
          :key="`h-${i}`"
          :x="h.x"
          :y="h.y"
          :width="h.w"
          :height="h.h"
          class="mp-hist"
          :class="h.up ? 'up' : 'down'"
        />
        <rect
          v-for="(v, i) in layout.vols"
          v-show="indicator === 'vol'"
          :key="`v-${i}`"
          :x="v.x"
          :y="v.y"
          :width="v.w"
          :height="v.h"
          class="mp-hist"
          :class="v.up ? 'up' : 'down'"
        />
        <path
          v-if="indicator === 'macd' && layout.dif"
          :d="layout.dif"
          class="mp-dif"
        />
        <path
          v-if="indicator === 'macd' && layout.dea"
          :d="layout.dea"
          class="mp-dea"
        />
        <path
          v-if="indicator === 'rsi' && layout.rsi"
          :d="layout.rsi"
          class="mp-rsi"
        />
      </svg>
      <div class="mp-legend">
        <span class="mp-vals">{{ layout.legend }}</span>
        <span class="mp-src">{{
          layout.fromTicks ? "tick 聚合" : "示意"
        }}</span>
      </div>
    </div>
  </div>
</template>

<style scoped>
.mp {
  display: flex;
  flex-direction: column;
  min-height: 0;
  flex: 1;
}

.mp-stage {
  position: relative;
  flex: 1;
  min-height: 0;
  background: var(--sunken);
  overflow: hidden;
}

.mp-svg {
  display: block;
  width: 100%;
  height: 100%;
  min-height: 96px;
}

.mp-zero {
  stroke: color-mix(in srgb, var(--rule) 85%, transparent);
  stroke-width: 1;
  stroke-dasharray: 3 3;
  fill: none;
}

.mp-hist {
  opacity: 0.72;
}

.mp-hist.up {
  fill: var(--down);
}

.mp-hist.down {
  fill: var(--up);
}

.mp-dif {
  fill: none;
  stroke: #e8e8e8;
  stroke-width: 1.15;
  stroke-linejoin: round;
}

.mp-dea {
  fill: none;
  stroke: #e8a547;
  stroke-width: 1.15;
  stroke-linejoin: round;
}

.mp-rsi {
  fill: none;
  stroke: #5b9cff;
  stroke-width: 1.2;
  stroke-linejoin: round;
}

.mp-legend {
  position: absolute;
  left: 6px;
  top: 2px;
  right: 6px;
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  align-items: baseline;
  font-size: 10px;
  font-weight: 650;
  pointer-events: none;
  font-family: var(--font-code);
}

.mp-vals {
  color: var(--ink);
  opacity: 0.92;
}

.mp-src {
  color: var(--faint);
  font-weight: 550;
  font-family: inherit;
}
</style>
