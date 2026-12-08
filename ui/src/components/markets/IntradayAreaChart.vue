<script setup lang="ts">
import { computed } from "vue";
import type { Tick } from "../../api/types";
import {
  aggregateBars,
  mergeLiveBars,
  seedBars,
  sma,
} from "./chartBars";
import { formatPrice } from "./format";

const props = defineProps<{
  inst: string;
  quote: Tick | null;
  ticks: Tick[];
  priceSeries: number[];
}>();

const chartModel = computed(() => {
  const bucket = 5_000;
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
    const base = Date.now() - props.priceSeries.length * 3000;
    props.priceSeries.forEach((p, i) => {
      if (!Number.isFinite(p)) return;
      points.push({ t: base + i * 3000, p, v: 1 });
    });
  }

  if (props.quote?.last != null) {
    points.push({
      t: Date.now(),
      p: Number(props.quote.last),
      v: 1,
    });
  }

  const live = aggregateBars(points, bucket, 64);
  const anchor = props.quote?.last ?? live[live.length - 1]?.c ?? null;
  const seeded =
    anchor != null
      ? seedBars(Number(anchor), 48, bucket, `${props.inst}:intraday`)
      : [];
  return mergeLiveBars(live, seeded, 10);
});

const layout = computed(() => {
  const { bars, fromTicks } = chartModel.value;
  const W = 480;
  const H = 220;
  const padL = 4;
  const padR = 44;
  const padT = 8;
  const areaH = 148;
  const gap = 6;
  const volH = 40;
  const volTop = padT + areaH + gap;

  if (!bars.length) {
    return {
      W,
      H,
      fromTicks,
      area: "",
      line: "",
      ma: "",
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
  const bodyW = Math.max(1.5, slot * 0.55);

  const yOf = (p: number) => padT + ((max - p) / span) * areaH;
  const closes = bars.map((b) => b.c);
  const ma5v = sma(closes, 5);

  let line = "";
  bars.forEach((b, i) => {
    const x = padL + i * slot + slot / 2;
    const y = yOf(b.c);
    line += line
      ? ` L${x.toFixed(1)} ${y.toFixed(1)}`
      : `M${x.toFixed(1)} ${y.toFixed(1)}`;
  });

  const firstX = padL + slot / 2;
  const lastX = padL + (bars.length - 1) * slot + slot / 2;
  const baseY = padT + areaH;
  const area = `${line} L${lastX.toFixed(1)} ${baseY} L${firstX.toFixed(1)} ${baseY} Z`;

  let ma = "";
  ma5v.forEach((v, i) => {
    if (v == null) return;
    const x = padL + i * slot + slot / 2;
    const y = yOf(v);
    ma += ma
      ? ` L${x.toFixed(1)} ${y.toFixed(1)}`
      : `M${x.toFixed(1)} ${y.toFixed(1)}`;
  });

  const maxV = Math.max(...bars.map((b) => b.v), 1);
  const vols = bars.map((b, i) => {
    const cx = padL + i * slot + slot / 2;
    const vh = Math.max(2, (b.v / maxV) * volH);
    return {
      x: cx - bodyW / 2,
      y: volTop + volH - vh,
      w: bodyW,
      h: vh,
      up: b.c >= b.o,
    };
  });

  const grid: number[] = [];
  const yTicks: { y: number; label: string }[] = [];
  for (let i = 0; i <= 3; i++) {
    const p = max - (span * i) / 3;
    const y = yOf(p);
    grid.push(y);
    yTicks.push({ y, label: formatPrice(p) });
  }

  const last = bars[bars.length - 1];
  return {
    W,
    H,
    fromTicks,
    area,
    line,
    ma,
    vols,
    yTicks,
    grid,
    lastY: last ? yOf(last.c) : null,
    lastLabel: last ? formatPrice(last.c) : "—",
  };
});
</script>

<template>
  <div class="ia">
    <div class="ia-stage" role="img" :aria-label="`${inst || '合约'} 分时`">
      <svg
        class="ia-svg"
        :viewBox="`0 0 ${layout.W} ${layout.H}`"
        preserveAspectRatio="none"
      >
        <defs>
          <linearGradient id="iaFill" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stop-color="#4d8dff" stop-opacity="0.45" />
            <stop offset="100%" stop-color="#4d8dff" stop-opacity="0.02" />
          </linearGradient>
        </defs>
        <line
          v-for="(gy, i) in layout.grid"
          :key="`g-${i}`"
          :x1="4"
          :x2="layout.W - 46"
          :y1="gy"
          :y2="gy"
          class="ia-grid"
        />
        <path v-if="layout.area" :d="layout.area" class="ia-area" />
        <path v-if="layout.line" :d="layout.line" class="ia-line" />
        <path v-if="layout.ma" :d="layout.ma" class="ia-ma" />
        <rect
          v-for="(v, i) in layout.vols"
          :key="`v-${i}`"
          :x="v.x"
          :y="v.y"
          :width="v.w"
          :height="v.h"
          class="ia-vol"
          :class="v.up ? 'up' : 'down'"
        />
        <text
          v-for="(yt, i) in layout.yTicks"
          :key="`yt-${i}`"
          :x="layout.W - 42"
          :y="yt.y + 3"
          class="ia-ylabel"
        >
          {{ yt.label }}
        </text>
        <text
          v-if="layout.lastY != null"
          :x="layout.W - 42"
          :y="layout.lastY + 3"
          class="ia-ylast"
        >
          {{ layout.lastLabel }}
        </text>
      </svg>
      <div class="ia-legend">
        <span class="ia-ma-lbl">MA</span>
        <span class="ia-src">{{
          layout.fromTicks ? "分时" : "示意 · 主连连续数据待接入"
        }}</span>
      </div>
    </div>
  </div>
</template>

<style scoped>
.ia {
  display: flex;
  flex-direction: column;
  min-height: 0;
  flex: 1;
}

.ia-stage {
  position: relative;
  flex: 1;
  min-height: 0;
  background: var(--sunken);
  overflow: hidden;
}

.ia-svg {
  display: block;
  width: 100%;
  height: 100%;
  min-height: 160px;
}

.ia-grid {
  stroke: color-mix(in srgb, var(--rule) 70%, transparent);
  stroke-width: 1;
  stroke-dasharray: 3 4;
}

.ia-area {
  fill: url(#iaFill);
}

.ia-line {
  fill: none;
  stroke: #5b9cff;
  stroke-width: 1.4;
  stroke-linejoin: round;
}

.ia-ma {
  fill: none;
  stroke: #e8c547;
  stroke-width: 1.1;
  opacity: 0.9;
}

.ia-vol {
  opacity: 0.55;
}

.ia-vol.up {
  fill: var(--down);
}

.ia-vol.down {
  fill: var(--up);
}

.ia-ylabel {
  fill: var(--faint);
  font-size: 9.5px;
  font-family: var(--font-code);
}

.ia-ylast {
  fill: var(--accent);
  font-size: 9.5px;
  font-weight: 700;
  font-family: var(--font-code);
}

.ia-legend {
  position: absolute;
  left: 8px;
  top: 4px;
  display: flex;
  gap: 8px;
  font-size: 10px;
  font-weight: 650;
  pointer-events: none;
}

.ia-ma-lbl {
  color: #e8c547;
}

.ia-src {
  color: var(--faint);
  font-weight: 550;
}
</style>
