<script setup lang="ts">
import { computed, ref, watch } from "vue";
import type { Tick } from "../../api/types";
import { instrumentName } from "../../data/instruments.stub";
import type { PricePoint } from "../../composables/useTickSeries";
import { formatChange, formatPrice } from "./format";

export type ChartTf = "tick" | "1m" | "5m" | "15m" | "60m" | "1d";

const TF_OPTIONS: { id: ChartTf; label: string }[] = [
  { id: "tick", label: "分时" },
  { id: "1m", label: "1min" },
  { id: "5m", label: "5min" },
  { id: "15m", label: "15min" },
  { id: "60m", label: "60min" },
  { id: "1d", label: "日K" },
];

type Candle = { t: number; o: number; h: number; l: number; c: number; v: number };

const props = defineProps<{
  inst: string;
  quote: Tick | null;
  cornMain: string;
  stale: boolean;
  loading: boolean;
  emptyWatchlist: boolean;
  inWatchlist: boolean;
  series: PricePoint[];
  sessionOpen: number | null;
}>();

const emit = defineEmits<{
  "add-to-watchlist": [];
}>();

const tf = ref<ChartTf>("tick");
const flash = ref(false);
const prevLast = ref<number | null>(null);

const name = computed(() => (props.inst ? instrumentName(props.inst) : "—"));
const isMain = computed(
  () =>
    Boolean(props.cornMain) &&
    props.inst.toLowerCase() === props.cornMain.toLowerCase(),
);

const chg = computed(() => formatChange(props.quote?.last, props.sessionOpen));

const lastCls = computed(() => {
  const last = props.quote?.last;
  const prev = prevLast.value;
  if (last == null || prev == null) return chg.value.dir;
  if (last > prev) return "chg-up";
  if (last < prev) return "chg-down";
  return chg.value.dir;
});

watch(
  () => props.quote?.last,
  (next, prev) => {
    if (typeof prev === "number") prevLast.value = prev;
    if (next != null && prev != null && next !== prev) {
      flash.value = false;
      requestAnimationFrame(() => {
        flash.value = true;
      });
    }
  },
);

watch(
  () => props.inst,
  () => {
    prevLast.value = null;
    flash.value = false;
  },
);

function bucketMs(id: ChartTf): number | null {
  switch (id) {
    case "1m":
      return 60_000;
    case "5m":
      return 300_000;
    case "15m":
      return 900_000;
    case "60m":
      return 3_600_000;
    case "1d":
      return 86_400_000;
    default:
      return null;
  }
}

/** Deterministic seed path around last so chart never looks empty before ticks accumulate. */
function seedAround(last: number, n = 48): PricePoint[] {
  const now = Math.floor(Date.now() / 60_000) * 60_000;
  const out: PricePoint[] = [];
  let p = last * (1 - 0.004);
  for (let i = 0; i < n; i++) {
    const wave = Math.sin(i / 5.2) * last * 0.00115;
    const wobble = Math.sin(i * 1.7) * last * 0.00035;
    p = Math.max(last * 0.975, Math.min(last * 1.025, last * (1 - 0.004) + wave + wobble));
    if (i === n - 1) p = last;
    out.push({ t: now - (n - i) * 15_000, p, vol: 0 });
  }
  return out;
}

const workingSeries = computed(() => {
  const live = props.series;
  const last = props.quote?.last;
  if (live.length >= 8) return live;
  if (last != null) {
    const seed = seedAround(Number(last));
    if (!live.length) return seed;
    return [...seed.slice(0, -live.length), ...live];
  }
  return live;
});

const candles = computed<Candle[]>(() => {
  const pts = workingSeries.value;
  const ms = bucketMs(tf.value);
  if (!ms) return [];
  const map = new Map<number, Candle>();
  for (const pt of pts) {
    const b = Math.floor(pt.t / ms) * ms;
    const cur = map.get(b);
    if (!cur) {
      map.set(b, { t: b, o: pt.p, h: pt.p, l: pt.p, c: pt.p, v: pt.vol });
    } else {
      cur.h = Math.max(cur.h, pt.p);
      cur.l = Math.min(cur.l, pt.p);
      cur.c = pt.p;
      cur.v = Math.max(cur.v, pt.vol);
    }
  }
  return Array.from(map.values()).sort((a, b) => a.t - b.t).slice(-80);
});

const VW = 640;
const VH = 280;
const PAD = { t: 12, r: 12, b: 28, l: 48 };

const chartGeom = computed(() => {
  const innerW = VW - PAD.l - PAD.r;
  const innerH = VH - PAD.t - PAD.b;

  if (tf.value === "tick") {
    const pts = workingSeries.value.slice(-160);
    if (pts.length < 2) return null;
    const prices = pts.map((p) => p.p);
    const min = Math.min(...prices);
    const max = Math.max(...prices);
    const span = max - min || max * 0.002 || 1;
    const yMin = min - span * 0.08;
    const yMax = max + span * 0.08;
    const ySpan = yMax - yMin || 1;
    const x0 = pts[0].t;
    const x1 = pts[pts.length - 1].t;
    const xSpan = x1 - x0 || 1;
    const line = pts
      .map((pt, i) => {
        const x = PAD.l + ((pt.t - x0) / xSpan) * innerW;
        const y = PAD.t + (1 - (pt.p - yMin) / ySpan) * innerH;
        return `${i === 0 ? "M" : "L"}${x.toFixed(1)} ${y.toFixed(1)}`;
      })
      .join(" ");
    const area = `${line} L${PAD.l + innerW} ${PAD.t + innerH} L${PAD.l} ${PAD.t + innerH} Z`;
    const lastY =
      PAD.t + (1 - (pts[pts.length - 1].p - yMin) / ySpan) * innerH;
    const grid = [0.25, 0.5, 0.75].map((r) => ({
      y: PAD.t + r * innerH,
      label: formatPrice(yMax - r * ySpan),
    }));
    return {
      mode: "tick" as const,
      line,
      area,
      lastY,
      grid,
      lastLabel: formatPrice(pts[pts.length - 1].p),
      dir: chg.value.dir,
    };
  }

  const bars = candles.value;
  if (bars.length < 1) return null;
  const highs = bars.map((b) => b.h);
  const lows = bars.map((b) => b.l);
  const min = Math.min(...lows);
  const max = Math.max(...highs);
  const span = max - min || max * 0.002 || 1;
  const yMin = min - span * 0.08;
  const yMax = max + span * 0.08;
  const ySpan = yMax - yMin || 1;
  const slot = innerW / Math.max(bars.length, 1);
  const bodyW = Math.max(2, Math.min(10, slot * 0.62));
  const shapes = bars.map((b, i) => {
    const cx = PAD.l + (i + 0.5) * slot;
    const yO = PAD.t + (1 - (b.o - yMin) / ySpan) * innerH;
    const yC = PAD.t + (1 - (b.c - yMin) / ySpan) * innerH;
    const yH = PAD.t + (1 - (b.h - yMin) / ySpan) * innerH;
    const yL = PAD.t + (1 - (b.l - yMin) / ySpan) * innerH;
    const up = b.c >= b.o;
    const top = Math.min(yO, yC);
    const h = Math.max(1.5, Math.abs(yC - yO));
    return { cx, yH, yL, top, h, up, bodyW };
  });
  const grid = [0.25, 0.5, 0.75].map((r) => ({
    y: PAD.t + r * innerH,
    label: formatPrice(yMax - r * ySpan),
  }));
  return { mode: "candle" as const, shapes, grid, dir: chg.value.dir };
});

const indicatorHint = computed(() => {
  const last = props.quote?.last;
  const open = props.sessionOpen;
  if (last == null || open == null) return "等待行情聚合…";
  const range =
    workingSeries.value.length > 1
      ? Math.max(...workingSeries.value.map((p) => p.p)) -
        Math.min(...workingSeries.value.map((p) => p.p))
      : 0;
  return `会话开盘 ${formatPrice(open)} · 波幅 ${formatPrice(range)} · 点 ${workingSeries.value.length}`;
});
</script>

<template>
  <section class="chart" :class="{ 'is-stale': stale }">
    <div v-if="loading" class="chart-skel" aria-hidden="true">
      <div class="skel tall" />
      <div class="skel" />
    </div>

    <div v-else-if="emptyWatchlist" class="chart-empty">
      <h2>添加合约以查看行情</h2>
      <p>左侧添加自选后，将自动订阅并展示报价与图区。</p>
    </div>

    <template v-else>
      <header class="chart-head">
        <div class="chart-title">
          <div class="title-row">
            <h2>
              <span class="code">{{ inst || "—" }}</span>
              <span class="name">{{ name }}</span>
              <span v-if="isMain" class="main-tag">主力</span>
            </h2>
            <p v-if="!inWatchlist && inst" class="temp">
              未在自选 ·
              <button type="button" class="link" @click="emit('add-to-watchlist')">
                加入自选
              </button>
            </p>
          </div>
          <div class="price-inline">
            <span
              class="last"
              :class="[lastCls, { flash }]"
              @animationend="flash = false"
            >
              {{ formatPrice(quote?.last) }}
            </span>
            <span class="chg" :class="chg.dir">
              {{ chg.text }}
              <em>{{ chg.pct }}</em>
            </span>
            <span class="chg-note" title="tick 无昨结字段；相对本会话首价">较会话</span>
          </div>
        </div>

        <div class="tf-row" role="tablist" aria-label="周期">
          <button
            v-for="opt in TF_OPTIONS"
            :key="opt.id"
            type="button"
            class="tf"
            :class="{ active: tf === opt.id }"
            @click="tf = opt.id"
          >
            {{ opt.label }}
          </button>
        </div>
      </header>

      <div class="chart-stage" role="img" :aria-label="`${inst} ${tf === 'tick' ? '分时' : 'K线'}`">
        <svg
          v-if="chartGeom"
          class="chart-svg"
          :viewBox="`0 0 ${VW} ${VH}`"
          preserveAspectRatio="none"
        >
          <defs>
            <linearGradient id="tickFill" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stop-color="currentColor" stop-opacity="0.22" />
              <stop offset="100%" stop-color="currentColor" stop-opacity="0.02" />
            </linearGradient>
          </defs>

          <line
            v-for="(g, i) in chartGeom.grid"
            :key="i"
            :x1="PAD.l"
            :x2="VW - PAD.r"
            :y1="g.y"
            :y2="g.y"
            class="grid-line"
          />
          <text
            v-for="(g, i) in chartGeom.grid"
            :key="`l${i}`"
            :x="PAD.l - 6"
            :y="g.y + 3"
            class="grid-label"
            text-anchor="end"
          >
            {{ g.label }}
          </text>

          <template v-if="chartGeom.mode === 'tick'">
            <path
              :d="chartGeom.area"
              fill="url(#tickFill)"
              class="tick-area"
              :class="chartGeom.dir"
            />
            <path
              :d="chartGeom.line"
              fill="none"
              class="tick-line"
              :class="chartGeom.dir"
              stroke-width="1.8"
              stroke-linejoin="round"
              stroke-linecap="round"
            />
            <line
              :x1="PAD.l"
              :x2="VW - PAD.r"
              :y1="chartGeom.lastY"
              :y2="chartGeom.lastY"
              class="last-guide"
              stroke-dasharray="3 4"
            />
            <text
              :x="VW - PAD.r"
              :y="chartGeom.lastY - 4"
              class="last-tag"
              :class="chartGeom.dir"
              text-anchor="end"
            >
              {{ chartGeom.lastLabel }}
            </text>
          </template>

          <template v-else>
            <g v-for="(s, i) in chartGeom.shapes" :key="i">
              <line
                :x1="s.cx"
                :x2="s.cx"
                :y1="s.yH"
                :y2="s.yL"
                class="wick"
                :class="s.up ? 'chg-up' : 'chg-down'"
              />
              <rect
                :x="s.cx - s.bodyW / 2"
                :y="s.top"
                :width="s.bodyW"
                :height="s.h"
                class="candle"
                :class="s.up ? 'chg-up' : 'chg-down'"
              />
            </g>
          </template>
        </svg>

        <div v-else class="chart-wait">
          <p>等待行情…</p>
          <p class="sub">连接后将用实时 tick 聚合分时 / K 线</p>
        </div>
      </div>

      <footer class="chart-ind">
        <span class="ind-label">指标</span>
        <span class="ind-chip">MA</span>
        <span class="ind-chip">VOL</span>
        <span class="ind-chip muted">MACD</span>
        <span class="ind-chip muted">KDJ</span>
        <span class="ind-meta">{{ indicatorHint }}</span>
        <span v-if="stale" class="ind-stale">数据可能过期</span>
      </footer>
    </template>
  </section>
</template>

<style scoped>
.chart {
  display: flex;
  flex-direction: column;
  min-height: 0;
  border: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  border-radius: var(--r-md);
  background:
    linear-gradient(
      165deg,
      color-mix(in srgb, var(--surface) 88%, var(--accent-soft)) 0%,
      var(--surface) 48%,
      color-mix(in srgb, var(--surface) 92%, var(--sunken)) 100%
    );
  overflow: hidden;
}

.chart-head {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-start;
  justify-content: space-between;
  gap: 10px 16px;
  padding: 12px 14px 8px;
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 65%, transparent);
}

.chart-title {
  display: grid;
  gap: 6px;
  min-width: 0;
}

.title-row h2 {
  margin: 0;
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 8px;
  font-size: 1rem;
}

.code {
  font-family: var(--font-code);
  font-weight: 700;
  letter-spacing: -0.02em;
}

.name {
  font-weight: 600;
  color: var(--ink-2);
  font-size: 0.92rem;
}

.main-tag {
  font-size: 11px;
  font-weight: 700;
  color: var(--warn);
  border: 1px solid color-mix(in srgb, var(--warn) 40%, var(--rule));
  background: var(--warn-soft);
  border-radius: 999px;
  padding: 1px 7px;
}

.temp {
  margin: 4px 0 0;
  font-size: 12px;
  color: var(--muted);
}

.link {
  border: none;
  background: transparent;
  color: var(--accent);
  font-weight: 650;
  cursor: pointer;
  padding: 0;
}

.price-inline {
  display: flex;
  align-items: baseline;
  gap: 10px;
  flex-wrap: wrap;
}

.last {
  font-family: var(--font-display);
  font-size: clamp(1.55rem, 2.6vw, 2rem);
  font-weight: 700;
  letter-spacing: -0.03em;
  font-variant-numeric: tabular-nums;
  line-height: 1;
  color: var(--ink);
}

.last.chg-up,
.chg.chg-up,
.last-tag.chg-up {
  color: var(--down);
}

.last.chg-down,
.chg.chg-down,
.last-tag.chg-down {
  color: var(--up);
}

.last.flash {
  animation: price-flash 0.45s ease;
}

.chg {
  font-family: var(--font-code);
  font-size: 13px;
  font-weight: 650;
  font-variant-numeric: tabular-nums;
}

.chg em {
  font-style: normal;
  margin-left: 6px;
}

.chg-note {
  font-size: 11px;
  color: var(--faint);
}

.tf-row {
  display: flex;
  flex-wrap: wrap;
  gap: 4px;
  padding-top: 2px;
}

.tf {
  border: 1px solid transparent;
  background: transparent;
  color: var(--muted);
  border-radius: var(--r-sm);
  padding: 4px 9px;
  font-size: 12px;
  font-weight: 650;
  cursor: pointer;
  font-family: var(--font-ui);
}

.tf:hover {
  background: var(--surface-2);
  color: var(--ink-2);
}

.tf.active {
  color: var(--accent);
  background: var(--accent-soft);
  border-color: color-mix(in srgb, var(--accent) 28%, var(--rule));
}

.chart-stage {
  flex: 1;
  min-height: 240px;
  padding: 4px 6px 0;
  position: relative;
}

.chart-svg {
  width: 100%;
  height: 100%;
  min-height: 240px;
  display: block;
  color: var(--accent);
}

.grid-line {
  stroke: color-mix(in srgb, var(--rule) 70%, transparent);
  stroke-width: 1;
}

.grid-label {
  fill: var(--faint);
  font-size: 10px;
  font-family: var(--font-code);
}

.tick-line {
  stroke: var(--accent);
}

.tick-line.chg-up,
.tick-area.chg-up {
  color: var(--down);
  stroke: var(--down);
}

.tick-line.chg-down,
.tick-area.chg-down {
  color: var(--up);
  stroke: var(--up);
}

.last-guide {
  stroke: color-mix(in srgb, var(--faint) 55%, transparent);
  stroke-width: 1;
}

.last-tag {
  fill: var(--ink-2);
  font-size: 11px;
  font-family: var(--font-code);
  font-weight: 700;
}

.wick {
  stroke-width: 1.2;
}

.wick.chg-up,
.candle.chg-up {
  stroke: var(--down);
  fill: var(--down);
}

.wick.chg-down,
.candle.chg-down {
  stroke: var(--up);
  fill: color-mix(in srgb, var(--up) 35%, var(--surface));
}

.chart-wait {
  height: 100%;
  min-height: 240px;
  display: grid;
  place-content: center;
  text-align: center;
  color: var(--muted);
  gap: 4px;
}

.chart-wait .sub {
  margin: 0;
  font-size: 12px;
  color: var(--faint);
}

.chart-wait p {
  margin: 0;
}

.chart-ind {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px 8px;
  padding: 8px 12px 10px;
  border-top: 1px solid color-mix(in srgb, var(--rule) 65%, transparent);
  background: color-mix(in srgb, var(--sunken) 35%, var(--surface));
  font-size: 11.5px;
}

.ind-label {
  color: var(--muted);
  font-weight: 650;
}

.ind-chip {
  border: 1px solid color-mix(in srgb, var(--rule) 80%, transparent);
  border-radius: 4px;
  padding: 1px 6px;
  color: var(--ink-2);
  font-weight: 650;
  font-family: var(--font-code);
  font-size: 11px;
}

.ind-chip.muted {
  color: var(--faint);
  opacity: 0.75;
}

.ind-meta {
  margin-left: auto;
  color: var(--faint);
  font-variant-numeric: tabular-nums;
}

.ind-stale {
  color: var(--warn);
  font-weight: 650;
}

.chart-empty {
  margin: auto;
  text-align: center;
  padding: 48px 16px;
}

.chart-empty h2 {
  margin: 0 0 8px;
  font-size: 1.1rem;
}

.chart-empty p {
  margin: 0;
  color: var(--muted);
  font-size: 13px;
}

.chart-skel {
  padding: 14px;
  display: grid;
  gap: 12px;
}

.skel {
  height: 48px;
  border-radius: 8px;
  background: linear-gradient(
    90deg,
    var(--sunken),
    var(--surface-2),
    var(--sunken)
  );
  background-size: 200% 100%;
  animation: skel 1.2s ease-in-out infinite;
}

.skel.tall {
  height: 220px;
}

.is-stale .last,
.is-stale .chart-svg {
  opacity: 0.55;
}

@keyframes price-flash {
  0% {
    filter: brightness(1.35);
  }
  100% {
    filter: brightness(1);
  }
}

@keyframes skel {
  0% {
    background-position: 100% 0;
  }
  100% {
    background-position: -100% 0;
  }
}
</style>
