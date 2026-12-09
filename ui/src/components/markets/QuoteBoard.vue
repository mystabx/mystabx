<script setup lang="ts">
import { computed, ref, watch } from "vue";
import type { Tick } from "../../api/types";
import { instrumentName } from "../../data/instruments.stub";
import { TIMEFRAMES, type TimeframeId } from "../../lib/chart/timeframes";
import {
  formatPct,
  formatPrice,
  formatSigned,
  quoteBaseline,
  quoteChange,
} from "../../lib/format";
import ContractInfoBar from "./ContractInfoBar.vue";
import IntradayChart from "./IntradayChart.vue";
import KlineChart from "./KlineChart.vue";

const props = withDefaults(
  defineProps<{
    inst: string;
    quote: Tick | null;
    ticks: Tick[];
    priceSeries: number[];
    sessionBase: number | null;
    sessionHigh: number | null;
    sessionLow: number | null;
    cornMain: string;
    /** When true, show 主连 badge even if inst ≠ cornMain (multi-product mains). */
    markAsMain?: boolean;
    stale: boolean;
    loading: boolean;
    inWatchlist: boolean;
    emptyWatchlist: boolean;
  }>(),
  { markAsMain: false },
);

const emit = defineEmits<{
  "add-to-watchlist": [];
  "remove-from-watchlist": [];
}>();

const timeframe = ref<TimeframeId>("1m");
const flash = ref(false);
const prevLast = ref<number | null>(null);

const name = computed(() => (props.inst ? instrumentName(props.inst) : "—"));
const isMain = computed(
  () =>
    props.markAsMain ||
    (Boolean(props.cornMain) &&
      props.inst.toLowerCase() === props.cornMain.toLowerCase()),
);

const chg = computed(() => quoteChange(props.quote, props.sessionBase));

const chartBaseline = computed(() =>
  quoteBaseline(props.quote, props.sessionBase),
);

const lastCls = computed(() => {
  if (chg.value.dir) return chg.value.dir;
  const last = props.quote?.last;
  const prev = prevLast.value;
  if (last == null || prev == null) return "";
  if (last > prev) return "chg-up";
  if (last < prev) return "chg-down";
  return "";
});

/** Session mean from recent ticks / series when exchange avg is unavailable. */
const avgPrice = computed(() => {
  const fromTicks = props.ticks
    .map((t) => t.last)
    .filter((p): p is number => p != null && Number.isFinite(Number(p)))
    .map(Number);
  const series = fromTicks.length
    ? fromTicks
    : props.priceSeries.filter((p) => Number.isFinite(p));
  if (!series.length) return null;
  return series.reduce((a, b) => a + b, 0) / series.length;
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
    timeframe.value = "1m";
  },
);
</script>

<template>
  <section class="qb" :class="{ 'is-stale': stale }">
    <div v-if="loading" class="qb-skel" aria-hidden="true">
      <div class="skel-block tall" />
      <div class="skel-block" />
    </div>

    <div v-else-if="emptyWatchlist" class="qb-empty">
      <h2>添加合约以查看行情</h2>
      <p>左侧添加自选后，将自动订阅并展示报价。</p>
    </div>

    <template v-else>
      <header class="qb-head">
        <div class="qb-row1">
          <h2 class="qb-title">
            <span class="qb-name">{{ name }}</span>
            <span v-if="isMain" class="qb-main">主连</span>
            <button
              v-if="inst && !inWatchlist"
              type="button"
              class="qb-wl-btn qb-wl-add"
              aria-label="加入自选"
              title="加入自选"
              @click="emit('add-to-watchlist')"
            >
              <svg class="qb-wl-icon" viewBox="0 0 12 12" width="10" height="10" aria-hidden="true" focusable="false">
                <rect x="5.25" y="2.25" width="1.5" height="7.5" rx="0.75" fill="currentColor" />
                <rect x="2.25" y="5.25" width="7.5" height="1.5" rx="0.75" fill="currentColor" />
              </svg>
            </button>
            <button
              v-else-if="inst && inWatchlist"
              type="button"
              class="qb-wl-btn qb-wl-remove"
              aria-label="移出自选"
              title="移出自选"
              @click="emit('remove-from-watchlist')"
            >
              <svg class="qb-wl-icon" viewBox="0 0 12 12" width="10" height="10" aria-hidden="true" focusable="false">
                <rect x="2.25" y="5.25" width="7.5" height="1.5" rx="0.75" fill="currentColor" />
              </svg>
            </button>
            <span
              class="qb-last"
              :class="[lastCls, { flash }]"
              @animationend="flash = false"
            >
              {{ formatPrice(quote?.last) }}
            </span>
            <span class="qb-chg" :class="chg.dir">
              {{ formatSigned(chg.abs) }}
            </span>
            <span class="qb-chg" :class="chg.dir">
              {{ formatPct(chg.pct) }}
            </span>
          </h2>
        </div>

        <div class="qb-tf" role="tablist" aria-label="周期">
          <button
            v-for="tf in TIMEFRAMES"
            :key="tf.id"
            type="button"
            role="tab"
            class="qb-chip"
            :class="{ active: timeframe === tf.id }"
            :aria-selected="timeframe === tf.id"
            @click="timeframe = tf.id"
          >
            {{ tf.label }}
          </button>
        </div>

        <p class="qb-meta">
          <span class="qb-code">{{ inst || "—" }}</span>
        </p>

        <ContractInfoBar
          :quote="quote"
          :session-base="sessionBase"
          :session-high="sessionHigh"
          :session-low="sessionLow"
          :avg-price="avgPrice"
          :stale="stale"
        />

        <p v-if="stale" class="qb-stale-tip">数据可能过期</p>
        <p v-else-if="inst && !quote" class="qb-wait">等待行情…</p>
      </header>

      <IntradayChart
        v-if="timeframe === 'tick'"
        :inst="inst"
        :quote="quote"
        :ticks="ticks"
        :pre-close="chartBaseline"
        :height="360"
        :max-data-points="20000"
        :update-interval-ms="50"
      />
      <KlineChart
        v-else
        :inst="inst"
        :quote="quote"
        :ticks="ticks"
        :timeframe="timeframe"
        :show-macd="false"
        :height="360"
        :max-data-points="20000"
        :update-interval-ms="50"
        :conflation="timeframe === '1m'"
      />
    </template>
  </section>
</template>

<style scoped>
.qb {
  display: flex;
  flex-direction: column;
  min-height: 0;
  height: 100%;
  border: none;
  border-radius: 0;
  background: color-mix(in srgb, var(--surface) 94%, var(--sunken));
  padding: 6px 8px 6px;
  gap: 4px;
}

.qb-head {
  display: flex;
  flex-direction: column;
  gap: 3px;
  flex-shrink: 0;
}

.qb-row1 {
  min-width: 0;
}

.qb-title {
  margin: 0;
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 8px;
  font-size: 13px;
  font-weight: 700;
  line-height: 1.3;
}

.qb-name {
  font-family: var(--font-ui);
  font-weight: 700;
  color: var(--mx-warn);
  font-size: 13.5px;
}

.qb-main {
  font-size: 10px;
  font-weight: 700;
  color: var(--warn);
  border: 1px solid color-mix(in srgb, var(--warn) 40%, var(--rule));
  background: var(--warn-soft);
  border-radius: 3px;
  padding: 0 5px;
  line-height: 1.5;
}

.qb-last,
.qb-chg {
  font-family: var(--font-code);
  font-variant-numeric: tabular-nums;
  font-weight: 700;
}

.qb-last {
  font-size: 15px;
  letter-spacing: -0.02em;
}

.qb-chg {
  font-size: 12.5px;
}

.qb-last.chg-up,
.qb-chg.chg-up,
.qb-meta-val.chg-up {
  color: var(--mx-up);
}

.qb-last.chg-down,
.qb-chg.chg-down,
.qb-meta-val.chg-down {
  color: var(--mx-down);
}

.qb-last.flash {
  animation: price-flash 0.45s ease;
}

.qb-wl-btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  align-self: center;
  flex-shrink: 0;
  box-sizing: border-box;
  width: 20px;
  height: 20px;
  padding: 0;
  margin: 0 0 0 2px;
  border-radius: 50%;
  border: 1.5px solid color-mix(in srgb, var(--accent) 65%, var(--rule));
  background: color-mix(in srgb, var(--accent-soft) 55%, transparent);
  color: var(--accent);
  cursor: pointer;
  line-height: 0;
  transition:
    background 0.14s ease,
    border-color 0.14s ease,
    color 0.14s ease,
    transform 0.12s ease,
    box-shadow 0.14s ease;
}

.qb-wl-icon {
  display: block;
  width: 10px;
  height: 10px;
  flex-shrink: 0;
  overflow: visible;
  pointer-events: none;
}

.qb-wl-btn:hover {
  background: var(--accent-soft);
  border-color: var(--accent);
  box-shadow: 0 0 0 2px color-mix(in srgb, var(--accent) 18%, transparent);
}

.qb-wl-btn:focus {
  outline: none;
}

.qb-wl-btn:focus-visible {
  border-color: var(--accent);
  box-shadow: 0 0 0 2px color-mix(in srgb, var(--accent) 28%, transparent);
}

.qb-wl-btn:active {
  transform: scale(0.94);
  background: color-mix(in srgb, var(--accent) 22%, var(--accent-soft));
}

.qb-wl-remove {
  border-color: color-mix(in srgb, var(--muted) 55%, var(--rule));
  background: color-mix(in srgb, var(--surface-2) 70%, transparent);
  color: var(--muted);
}

.qb-wl-remove:hover {
  border-color: color-mix(in srgb, var(--down) 55%, var(--rule));
  background: color-mix(in srgb, var(--down) 12%, var(--surface));
  color: var(--down);
  box-shadow: 0 0 0 2px color-mix(in srgb, var(--down) 14%, transparent);
}

.qb-wl-remove:focus-visible {
  border-color: color-mix(in srgb, var(--down) 55%, var(--rule));
  box-shadow: 0 0 0 2px color-mix(in srgb, var(--down) 22%, transparent);
}

.qb-wl-remove:active {
  background: color-mix(in srgb, var(--down) 20%, var(--surface));
}

.qb-tf {
  display: flex;
  flex-wrap: wrap;
  gap: 2px;
}

.qb-chip {
  border: 1px solid transparent;
  background: transparent;
  color: var(--muted);
  border-radius: 3px;
  padding: 1px 7px;
  font-size: 11px;
  font-weight: 650;
  cursor: pointer;
  font-family: var(--font-ui);
}

.qb-chip:hover {
  color: var(--ink);
  background: color-mix(in srgb, var(--surface-2) 80%, transparent);
}

.qb-chip.active {
  color: var(--accent);
  background: var(--accent-soft);
  border-color: color-mix(in srgb, var(--accent) 35%, var(--rule));
}

.qb-meta {
  margin: 0;
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 6px;
  font-size: 11.5px;
  line-height: 1.35;
  font-variant-numeric: tabular-nums;
}

.qb-code {
  font-family: var(--font-code);
  font-weight: 650;
  color: var(--muted);
  letter-spacing: -0.02em;
}

.qb-meta-label {
  color: var(--muted);
  font-weight: 550;
}

.qb-meta-val {
  font-family: var(--font-code);
  font-weight: 650;
  color: var(--ink);
}

.qb-stale-tip,
.qb-wait {
  margin: 0;
  font-size: 11.5px;
  color: var(--warn);
  flex-shrink: 0;
}

.qb-wait {
  color: var(--muted);
}

.qb-empty {
  margin: auto;
  text-align: center;
  padding: 40px 16px;
}

.qb-empty h2 {
  margin: 0 0 8px;
  font-size: 1.1rem;
}

.qb-empty p {
  margin: 0;
  color: var(--muted);
  font-size: 13px;
}

.qb-skel {
  display: grid;
  gap: 12px;
}

.skel-block {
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

.skel-block.tall {
  height: 88px;
}

.is-stale .qb-last,
.is-stale .qb-chg,
.is-stale .qb-meta-val {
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
