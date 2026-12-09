<script setup lang="ts">
import { computed } from "vue";
import type { DepthLevel, Tick } from "../../api/types";
import {
  formatPct,
  formatPrice,
  formatSigned,
  formatVol,
  preferPrice,
  quoteChange,
} from "../../lib/format";

const props = withDefaults(
  defineProps<{
    quote: Tick | null;
    sessionBase: number | null;
    sessionHigh: number | null;
    sessionLow: number | null;
    stale: boolean;
    /** Visible depth levels (1–5). */
    levels?: number;
  }>(),
  { levels: 5 },
);

const emit = defineEmits<{
  /** Click a book row to fill order price (trading desk reuse). */
  levelClick: [payload: { side: "bid" | "ask"; level: number; price: number }];
}>();

const chg = computed(() => quoteChange(props.quote, props.sessionBase));

const openPx = computed(() => preferPrice(props.quote?.open, props.sessionBase));
const highPx = computed(() => preferPrice(props.quote?.high, props.sessionHigh));
const lowPx = computed(() => preferPrice(props.quote?.low, props.sessionLow));

const lastCls = computed(() => chg.value.dir);

const nLevels = computed(() =>
  Math.min(5, Math.max(1, Math.trunc(props.levels))),
);

function levelPrice(side: "bid" | "ask", level: number): number | null {
  const q = props.quote;
  if (!q) return null;
  const key = `${side}${level}` as keyof Tick;
  const v = q[key];
  return typeof v === "number" ? v : v == null ? null : Number(v);
}

function levelQty(side: "bid" | "ask", level: number): number | null {
  const q = props.quote;
  if (!q) return null;
  const key = `${side}Vol${level}` as keyof Tick;
  const v = q[key];
  return typeof v === "number" ? v : v == null ? null : Number(v);
}

const askRows = computed<DepthLevel[]>(() => {
  const rows: DepthLevel[] = [];
  for (let i = nLevels.value; i >= 1; i--) {
    rows.push({
      side: "ask",
      level: i,
      price: levelPrice("ask", i),
      qty: levelQty("ask", i),
    });
  }
  return rows;
});

const bidRows = computed<DepthLevel[]>(() => {
  const rows: DepthLevel[] = [];
  for (let i = 1; i <= nLevels.value; i++) {
    rows.push({
      side: "bid",
      level: i,
      price: levelPrice("bid", i),
      qty: levelQty("bid", i),
    });
  }
  return rows;
});

/** Approximate buy/sell pressure from bid/ask proximity to last. */
const pressure = computed(() => {
  const bid = props.quote?.bid1;
  const ask = props.quote?.ask1;
  if (bid == null || ask == null) return { bidPct: 50, askPct: 50 };
  const mid = (Number(bid) + Number(ask)) / 2;
  const last = props.quote?.last ?? mid;
  const span = Number(ask) - Number(bid) || 1;
  const raw = (Number(last) - Number(bid)) / span;
  const bidPct = Math.round(Math.min(85, Math.max(15, (1 - raw) * 100)));
  return { bidPct, askPct: 100 - bidPct };
});

const sideLabel = (side: "bid" | "ask", level: number) =>
  `${side === "bid" ? "买" : "卖"}${["一", "二", "三", "四", "五"][level - 1] || level}`;

function onLevelClick(row: DepthLevel) {
  if (row.price == null || !Number.isFinite(row.price)) return;
  emit("levelClick", { side: row.side, level: row.level, price: row.price });
}
</script>

<template>
  <section class="depth" :class="{ 'is-stale': stale }">
    <div class="depth-hero">
      <div class="hero-last" :class="lastCls">
        {{ formatPrice(quote?.last) }}
      </div>
      <div class="hero-chg" :class="chg.dir">
        <span>{{ formatSigned(chg.abs) }}</span>
        <span>{{ formatPct(chg.pct) }}</span>
      </div>
    </div>

    <dl class="depth-stats">
      <div>
        <dt>开</dt>
        <dd>{{ formatPrice(openPx) }}</dd>
      </div>
      <div>
        <dt>高</dt>
        <dd class="up">{{ formatPrice(highPx) }}</dd>
      </div>
      <div>
        <dt>低</dt>
        <dd class="dn">{{ formatPrice(lowPx) }}</dd>
      </div>
      <div>
        <dt>量</dt>
        <dd>{{ formatVol(quote?.vol) }}</dd>
      </div>
    </dl>

    <div class="depth-bar" aria-hidden="true">
      <div class="bar-bid" :style="{ width: pressure.bidPct + '%' }" />
      <div class="bar-ask" :style="{ width: pressure.askPct + '%' }" />
    </div>
    <div class="depth-bar-lbl">
      <span>买 {{ pressure.bidPct }}%</span>
      <span>卖 {{ pressure.askPct }}%</span>
    </div>

    <div class="depth-book" role="list" aria-label="五档盘口">
      <button
        v-for="row in askRows"
        :key="`ask-${row.level}`"
        type="button"
        class="book-row ask"
        role="listitem"
        :aria-label="`${sideLabel('ask', row.level)} ${formatPrice(row.price)}`"
        :disabled="row.price == null"
        @click="onLevelClick(row)"
      >
        <span class="depth-side">{{ sideLabel("ask", row.level) }}</span>
        <span class="px">{{ formatPrice(row.price) }}</span>
        <span class="qty">{{ formatVol(row.qty) }}</span>
      </button>

      <div class="book-mid" aria-hidden="true">
        <span>最新</span>
        <span class="px" :class="lastCls">{{ formatPrice(quote?.last) }}</span>
      </div>

      <button
        v-for="row in bidRows"
        :key="`bid-${row.level}`"
        type="button"
        class="book-row bid"
        role="listitem"
        :aria-label="`${sideLabel('bid', row.level)} ${formatPrice(row.price)}`"
        :disabled="row.price == null"
        @click="onLevelClick(row)"
      >
        <span class="depth-side">{{ sideLabel("bid", row.level) }}</span>
        <span class="px">{{ formatPrice(row.price) }}</span>
        <span class="qty">{{ formatVol(row.qty) }}</span>
      </button>
    </div>
  </section>
</template>

<style scoped>
.depth {
  border: none;
  border-radius: 0;
  background: transparent;
  padding: 8px 10px 6px;
  display: grid;
  gap: 5px;
  contain: layout paint;
}

.depth-hero {
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 10px;
  padding-bottom: 2px;
}

.hero-last {
  font-family: var(--font-display);
  font-size: clamp(1.55rem, 2.4vw, 1.95rem);
  font-weight: 750;
  letter-spacing: -0.03em;
  font-variant-numeric: tabular-nums;
  line-height: 1;
  color: var(--ink);
}

.hero-last.chg-up,
.hero-chg.chg-up {
  color: var(--mx-up);
}

.hero-last.chg-down,
.hero-chg.chg-down {
  color: var(--mx-down);
}

.hero-chg {
  display: flex;
  flex-direction: column;
  align-items: flex-end;
  gap: 1px;
  font-size: 12px;
  font-weight: 700;
  font-variant-numeric: tabular-nums;
  font-family: var(--font-code);
  color: var(--ink-2);
  padding-bottom: 2px;
  line-height: 1.2;
}

.depth-stats {
  margin: 0;
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 1px 12px;
  padding: 2px 0 1px;
}

.depth-stats > div {
  display: flex;
  justify-content: space-between;
  align-items: baseline;
  gap: 6px;
  font-size: 11px;
  line-height: 1.45;
}

.depth-stats dt {
  color: var(--muted);
  font-weight: 550;
}

.depth-stats dd {
  margin: 0;
  font-family: var(--font-code);
  font-weight: 650;
  font-variant-numeric: tabular-nums;
  color: var(--ink);
}

.depth-stats dd.up {
  color: var(--mx-up);
}

.depth-stats dd.dn {
  color: var(--mx-down);
}

.depth-bar {
  display: flex;
  height: 4px;
  border-radius: 999px;
  overflow: hidden;
  background: var(--sunken);
  margin-top: 1px;
}

.bar-bid {
  background: var(--mx-up);
}

.bar-ask {
  background: var(--mx-down);
}

.depth-bar-lbl {
  display: flex;
  justify-content: space-between;
  font-size: 10px;
  color: var(--faint);
  font-weight: 600;
  margin-top: -2px;
}

.depth-book {
  display: grid;
  gap: 1px;
  margin-top: 1px;
}

.book-row {
  display: grid;
  grid-template-columns: 36px 1fr 40px;
  gap: 6px;
  align-items: center;
  font-size: 11.5px;
  padding: 2px 6px;
  border-radius: 3px;
  font-variant-numeric: tabular-nums;
  appearance: none;
  border: none;
  width: 100%;
  text-align: left;
  cursor: pointer;
  background: transparent;
  color: inherit;
}

.book-row:disabled {
  cursor: default;
  opacity: 0.7;
}

.book-row:not(:disabled):hover {
  outline: 1px solid color-mix(in srgb, var(--mx-accent) 40%, transparent);
}

.book-row:focus-visible {
  outline: 2px solid var(--mx-accent);
  outline-offset: 1px;
}

.book-row.ask {
  background: color-mix(in srgb, var(--mx-down) 12%, transparent);
}

.book-row.bid {
  background: color-mix(in srgb, var(--mx-up) 12%, transparent);
}

.book-mid {
  display: grid;
  grid-template-columns: 36px 1fr;
  gap: 6px;
  padding: 3px 6px;
  font-size: 10.5px;
  color: var(--muted);
  font-weight: 600;
}

.book-mid .px {
  font-family: var(--font-code);
  font-weight: 700;
  font-variant-numeric: tabular-nums;
}

.book-mid .px.chg-up {
  color: var(--mx-up);
}

.book-mid .px.chg-down {
  color: var(--mx-down);
}

.book-row .depth-side {
  color: var(--muted);
  font-size: 10.5px;
  font-weight: 600;
}

.book-row .px {
  font-family: var(--font-code);
  font-weight: 700;
}

.book-row.ask .px {
  color: var(--mx-down);
}

.book-row.bid .px {
  color: var(--mx-up);
}

.book-row .qty {
  text-align: right;
  color: var(--faint);
  font-size: 10.5px;
  font-family: var(--font-code);
}

.is-stale .depth-stats dd,
.is-stale .px,
.is-stale .hero-last {
  opacity: 0.55;
}
</style>
