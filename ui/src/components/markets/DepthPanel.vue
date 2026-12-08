<script setup lang="ts">
import { computed } from "vue";
import type { Tick } from "../../api/types";
import {
  formatPct,
  formatPrice,
  formatSigned,
  formatVol,
  sessionChange,
  spread,
} from "./format";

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
    <div class="depth-last" :class="lastCls">
      {{ formatPrice(quote?.last) }}
    </div>
    <div class="depth-chg" :class="lastCls">
      <span>{{ formatSigned(chg.abs) }}</span>
      <span>{{ formatPct(chg.pct) }}</span>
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
      <div>
        <dt>价差</dt>
        <dd>{{ spread(quote?.bid1, quote?.ask1) }}</dd>
      </div>
      <div>
        <dt>昨结</dt>
        <dd>—</dd>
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
        <span class="side">卖一</span>
        <span class="px">{{ formatPrice(quote?.ask1) }}</span>
        <span class="qty">—</span>
      </div>
      <div class="book-row bid">
        <span class="side">买一</span>
        <span class="px">{{ formatPrice(quote?.bid1) }}</span>
        <span class="qty">—</span>
      </div>
    </div>
    <p class="depth-note">挂量 / 五档待后端扩展 · 开高低为会话观察值</p>
  </section>
</template>

<style scoped>
.depth {
  border: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  border-radius: var(--r-sm);
  background: color-mix(in srgb, var(--surface) 92%, var(--sunken));
  padding: 10px 10px 8px;
  display: grid;
  gap: 6px;
}

.depth-last {
  font-family: var(--font-display);
  font-size: 1.75rem;
  font-weight: 750;
  letter-spacing: -0.03em;
  font-variant-numeric: tabular-nums;
  line-height: 1;
  color: var(--ink);
}

.depth-last.chg-up,
.depth-chg.chg-up {
  color: var(--down);
}

.depth-last.chg-down,
.depth-chg.chg-down {
  color: var(--up);
}

.depth-chg {
  display: flex;
  gap: 8px;
  font-size: 12.5px;
  font-weight: 700;
  font-family: var(--font-code);
  font-variant-numeric: tabular-nums;
  color: var(--ink-2);
}

.depth-stats {
  margin: 0;
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 3px 10px;
}

.depth-stats > div {
  display: flex;
  justify-content: space-between;
  align-items: baseline;
  gap: 6px;
  font-size: 11.5px;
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
  color: var(--down);
}

.depth-stats dd.dn,
.depth-stats dd.ask {
  color: var(--up);
}

.depth-bar {
  display: flex;
  height: 6px;
  border-radius: 999px;
  overflow: hidden;
  background: var(--sunken);
  margin-top: 2px;
}

.bar-bid {
  background: var(--down);
}

.bar-ask {
  background: var(--up);
}

.depth-bar-lbl {
  display: flex;
  justify-content: space-between;
  font-size: 10px;
  color: var(--faint);
  font-weight: 600;
}

.depth-book {
  display: grid;
  gap: 4px;
  margin-top: 2px;
}

.book-row {
  display: grid;
  grid-template-columns: 36px 1fr 36px;
  gap: 6px;
  align-items: center;
  font-size: 12px;
  padding: 5px 8px;
  border-radius: 4px;
  font-variant-numeric: tabular-nums;
}

.book-row.ask {
  background: color-mix(in srgb, var(--up-soft) 70%, transparent);
}

.book-row.bid {
  background: color-mix(in srgb, var(--down-soft) 70%, transparent);
}

.book-row .side {
  color: var(--muted);
  font-size: 11px;
  font-weight: 600;
}

.book-row .px {
  font-family: var(--font-code);
  font-weight: 700;
}

.book-row.ask .px {
  color: var(--up);
}

.book-row.bid .px {
  color: var(--down);
}

.book-row .qty {
  text-align: right;
  color: var(--faint);
  font-size: 11px;
}

.depth-note {
  margin: 0;
  font-size: 10px;
  color: var(--faint);
}

.is-stale .depth-last,
.is-stale .depth-stats dd,
.is-stale .px {
  opacity: 0.55;
}
</style>
