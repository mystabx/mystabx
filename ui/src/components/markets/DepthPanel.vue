<script setup lang="ts">
import { computed } from "vue";
import type { Tick } from "../../api/types";
import {
  formatPct,
  formatPrice,
  formatSigned,
  formatVol,
  sessionChange,
} from "../../lib/format";

const props = defineProps<{
  quote: Tick | null;
  sessionBase: number | null;
  /** Session high / low from observed ticks. */
  sessionHigh: number | null;
  sessionLow: number | null;
  stale: boolean;
}>();

const chg = computed(() =>
  sessionChange(props.quote?.last, props.sessionBase),
);

const lastCls = computed(() => chg.value.dir);

/** Approximate buy/sell pressure from bid/ask proximity to last. */
const pressure = computed(() => {
  const bid = props.quote?.bid1;
  const ask = props.quote?.ask1;
  if (bid == null || ask == null) return { bidPct: 50, askPct: 50 };
  const mid = (Number(bid) + Number(ask)) / 2;
  const last = props.quote?.last ?? mid;
  const span = Number(ask) - Number(bid) || 1;
  // Closer to ask ⇒ buy pressure (red in CN futures sense of "up side")
  const raw = (Number(last) - Number(bid)) / span;
  const bidPct = Math.round(Math.min(85, Math.max(15, (1 - raw) * 100)));
  return { bidPct, askPct: 100 - bidPct };
});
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
        <dd>{{ formatPrice(sessionBase) }}</dd>
      </div>
      <div>
        <dt>高</dt>
        <dd class="up">{{ formatPrice(sessionHigh) }}</dd>
      </div>
      <div>
        <dt>低</dt>
        <dd class="dn">{{ formatPrice(sessionLow) }}</dd>
      </div>
      <div>
        <dt>量</dt>
        <dd>{{ formatVol(quote?.vol) }}</dd>
      </div>
      <div>
        <dt>买一</dt>
        <dd class="bid">{{ formatPrice(quote?.bid1) }}</dd>
      </div>
      <div>
        <dt>卖一</dt>
        <dd class="ask">{{ formatPrice(quote?.ask1) }}</dd>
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

    <div class="depth-book">
      <div class="book-row ask">
        <span class="depth-side">卖一</span>
        <span class="px">{{ formatPrice(quote?.ask1) }}</span>
        <span class="qty">—</span>
      </div>
      <div class="book-row bid">
        <span class="depth-side">买一</span>
        <span class="px">{{ formatPrice(quote?.bid1) }}</span>
        <span class="qty">—</span>
      </div>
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

.depth-stats dd.up,
.depth-stats dd.bid {
  color: var(--mx-up);
}

.depth-stats dd.dn,
.depth-stats dd.ask {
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
  gap: 2px;
  margin-top: 1px;
}

.book-row {
  display: grid;
  grid-template-columns: 36px 1fr 36px;
  gap: 6px;
  align-items: center;
  font-size: 11.5px;
  padding: 3px 6px;
  border-radius: 3px;
  font-variant-numeric: tabular-nums;
}

.book-row.ask {
  background: color-mix(in srgb, var(--mx-down) 12%, transparent);
}

.book-row.bid {
  background: color-mix(in srgb, var(--mx-up) 12%, transparent);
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
}

.is-stale .depth-stats dd,
.is-stale .px,
.is-stale .hero-last {
  opacity: 0.55;
}
</style>
