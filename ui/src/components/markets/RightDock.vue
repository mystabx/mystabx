<script setup lang="ts">
import { computed, ref, watch } from "vue";
import { RouterLink } from "vue-router";
import type { Tick } from "../../api/types";
import { instrumentName } from "../../data/instruments.stub";
import type { PricePoint } from "../../composables/useTickSeries";
import {
  formatChange,
  formatPrice,
  formatTickTime,
  formatVol,
  spread,
} from "./format";

const props = defineProps<{
  inst: string;
  quote: Tick | null;
  ticks: Tick[];
  series: PricePoint[];
  sessionOpen: number | null;
  stale: boolean;
  paused: boolean;
}>();

const emit = defineEmits<{
  "update:paused": [value: boolean];
  clear: [];
}>();

const flash = ref(false);
const prevLast = ref<number | null>(null);

const chg = computed(() => formatChange(props.quote?.last, props.sessionOpen));

const ohlc = computed(() => {
  const pts = props.series;
  const last = props.quote?.last ?? null;
  if (!pts.length) {
    return {
      open: props.sessionOpen,
      high: last,
      low: last,
      close: last,
    };
  }
  const prices = pts.map((p) => p.p);
  return {
    open: props.sessionOpen ?? prices[0],
    high: Math.max(...prices),
    low: Math.min(...prices),
    close: last ?? prices[prices.length - 1],
  };
});

const depthBias = computed(() => {
  const bid = props.quote?.bid1;
  const ask = props.quote?.ask1;
  const last = props.quote?.last;
  if (bid == null || ask == null || last == null) {
    return { buy: 50, sell: 50 };
  }
  const mid = (Number(bid) + Number(ask)) / 2;
  const span = Math.max(Number(ask) - Number(bid), mid * 0.0008, 0.01);
  /* lean buy when last closer to ask (buying pressure into offer) */
  const raw = 50 + ((Number(last) - mid) / span) * 18;
  const buy = Math.max(28, Math.min(72, raw));
  return { buy, sell: 100 - buy };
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

const lastCls = computed(() => {
  const last = props.quote?.last;
  const prev = prevLast.value;
  if (last != null && prev != null) {
    if (last > prev) return "chg-up";
    if (last < prev) return "chg-down";
  }
  return chg.value.dir;
});
</script>

<template>
  <aside class="dock" :class="{ 'is-stale': stale }">
    <section class="panel stats">
      <header class="panel-head">
        <h3>{{ inst ? instrumentName(inst) : "报价" }}</h3>
        <span class="code">{{ inst || "—" }}</span>
      </header>

      <div
        class="big-last"
        :class="[lastCls, { flash }]"
        @animationend="flash = false"
      >
        {{ formatPrice(quote?.last) }}
      </div>
      <div class="chg-row" :class="chg.dir">
        <span>{{ chg.text }}</span>
        <span>{{ chg.pct }}</span>
        <span class="note">较会话</span>
      </div>

      <dl class="stats-grid">
        <div>
          <dt>开</dt>
          <dd>{{ formatPrice(ohlc.open) }}</dd>
        </div>
        <div>
          <dt>高</dt>
          <dd class="chg-up">{{ formatPrice(ohlc.high) }}</dd>
        </div>
        <div>
          <dt>低</dt>
          <dd class="chg-down">{{ formatPrice(ohlc.low) }}</dd>
        </div>
        <div>
          <dt>收</dt>
          <dd>{{ formatPrice(ohlc.close) }}</dd>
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
          <dt>量</dt>
          <dd>{{ formatVol(quote?.vol) }}</dd>
        </div>
        <div class="span2">
          <dt>时间</dt>
          <dd>{{ formatTickTime(quote?.ts) }}</dd>
        </div>
      </dl>

      <div class="depth-bar" aria-label="买卖力量示意">
        <div class="depth-fill bid" :style="{ width: depthBias.buy + '%' }">
          <span>买 {{ depthBias.buy.toFixed(0) }}%</span>
        </div>
        <div class="depth-fill ask" :style="{ width: depthBias.sell + '%' }">
          <span>卖 {{ depthBias.sell.toFixed(0) }}%</span>
        </div>
      </div>
      <div class="depth-prices">
        <span class="bid">{{ formatPrice(quote?.bid1) }}</span>
        <span class="mid">{{ formatPrice(quote?.last) }}</span>
        <span class="ask">{{ formatPrice(quote?.ask1) }}</span>
      </div>
    </section>

    <section class="panel tape" :class="{ 'is-paused': paused }">
      <header class="panel-head">
        <h3>分时成交</h3>
        <div class="tape-actions">
          <button
            type="button"
            class="mini-btn"
            @click="emit('update:paused', !paused)"
          >
            {{ paused ? "继续" : "暂停" }}
          </button>
          <button type="button" class="mini-btn" @click="emit('clear')">
            清空
          </button>
        </div>
      </header>
      <div class="tape-wrap">
        <table>
          <thead>
            <tr>
              <th>时间</th>
              <th>价</th>
              <th>量</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="!ticks.length">
              <td colspan="3" class="empty">暂无成交</td>
            </tr>
            <tr v-for="(t, i) in ticks" :key="`${t.seq ?? i}-${t.ts ?? i}`">
              <td>{{ formatTickTime(t.ts) }}</td>
              <td>{{ formatPrice(t.last) }}</td>
              <td>{{ formatVol(t.vol) }}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>

    <section class="panel trade-cta">
      <h3>交易</h3>
      <p>
        行情页不下单。前往交易台查看盘口并下单，合约将自动带入。
      </p>
      <RouterLink
        class="cta"
        :to="{ name: 'backend-trading', query: inst ? { inst } : {} }"
      >
        去交易台 →
      </RouterLink>
    </section>
  </aside>
</template>

<style scoped>
.dock {
  display: flex;
  flex-direction: column;
  gap: 10px;
  min-height: 0;
}

.panel {
  border: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  border-radius: var(--r-md);
  background: color-mix(in srgb, var(--surface) 92%, var(--sunken));
  padding: 10px 12px 12px;
  display: flex;
  flex-direction: column;
  min-height: 0;
}

.panel-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  margin-bottom: 8px;
}

.panel-head h3,
.trade-cta h3 {
  margin: 0;
  font-size: 12.5px;
  font-weight: 700;
  color: var(--ink-2);
}

.panel-head .code {
  font-family: var(--font-code);
  font-size: 11.5px;
  color: var(--faint);
}

.big-last {
  font-family: var(--font-display);
  font-size: clamp(1.9rem, 3vw, 2.35rem);
  font-weight: 750;
  letter-spacing: -0.03em;
  font-variant-numeric: tabular-nums;
  line-height: 1;
  color: var(--ink);
}

.big-last.chg-up,
.chg-row.chg-up,
.stats-grid .chg-up,
.depth-prices .bid,
.stats-grid dd.bid {
  color: var(--down);
}

.big-last.chg-down,
.chg-row.chg-down,
.stats-grid .chg-down,
.depth-prices .ask,
.stats-grid dd.ask {
  color: var(--up);
}

.big-last.flash {
  animation: price-flash 0.45s ease;
}

.chg-row {
  display: flex;
  gap: 10px;
  align-items: baseline;
  margin: 6px 0 12px;
  font-family: var(--font-code);
  font-size: 13px;
  font-weight: 650;
  font-variant-numeric: tabular-nums;
}

.chg-row .note {
  font-family: var(--font-ui);
  font-size: 11px;
  font-weight: 550;
  color: var(--faint);
}

.stats-grid {
  margin: 0;
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 8px 12px;
}

.stats-grid > div {
  display: grid;
  gap: 2px;
}

.stats-grid .span2 {
  grid-column: 1 / -1;
}

.stats-grid dt {
  font-size: 11px;
  color: var(--muted);
  font-weight: 550;
}

.stats-grid dd {
  margin: 0;
  font-size: 13.5px;
  font-weight: 650;
  font-variant-numeric: tabular-nums;
  font-family: var(--font-code);
  color: var(--ink);
}

.depth-bar {
  margin-top: 12px;
  display: flex;
  height: 22px;
  border-radius: 4px;
  overflow: hidden;
  background: var(--sunken);
}

.depth-fill {
  display: flex;
  align-items: center;
  justify-content: center;
  min-width: 0;
  font-size: 10.5px;
  font-weight: 700;
  color: #fff;
  transition: width 0.35s var(--ease);
}

.depth-fill.bid {
  background: color-mix(in srgb, var(--down) 82%, #000);
}

.depth-fill.ask {
  background: color-mix(in srgb, var(--up) 82%, #000);
}

.depth-fill span {
  white-space: nowrap;
  padding: 0 4px;
  overflow: hidden;
  text-overflow: ellipsis;
}

.depth-prices {
  display: grid;
  grid-template-columns: 1fr auto 1fr;
  gap: 8px;
  margin-top: 6px;
  font-family: var(--font-code);
  font-size: 12px;
  font-weight: 650;
  font-variant-numeric: tabular-nums;
}

.depth-prices .mid {
  color: var(--ink-2);
}

.depth-prices .bid {
  text-align: left;
}

.depth-prices .ask {
  text-align: right;
}

.tape {
  flex: 1;
}

.tape-actions {
  display: flex;
  gap: 4px;
}

.mini-btn {
  border: 1px solid var(--rule);
  background: var(--surface);
  color: var(--ink-2);
  border-radius: var(--r-sm);
  padding: 2px 7px;
  font-size: 11px;
  font-weight: 600;
  cursor: pointer;
}

.mini-btn:hover {
  border-color: var(--rule-strong);
}

.tape-wrap {
  overflow: auto;
  min-height: 110px;
  max-height: 220px;
}

table {
  width: 100%;
  border-collapse: collapse;
  font-size: 11.5px;
  font-variant-numeric: tabular-nums;
}

th,
td {
  padding: 4px 2px;
  text-align: right;
  white-space: nowrap;
}

th:first-child,
td:first-child {
  text-align: left;
}

th {
  color: var(--muted);
  font-weight: 600;
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 80%, transparent);
  position: sticky;
  top: 0;
  background: color-mix(in srgb, var(--surface) 96%, var(--sunken));
}

td {
  color: var(--ink-2);
  font-family: var(--font-code);
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 40%, transparent);
}

td.empty {
  text-align: center;
  color: var(--muted);
  font-family: var(--font-ui);
  padding: 16px 8px;
}

.is-paused .panel-head h3::after {
  content: " · 已暂停";
  color: var(--warn);
  font-weight: 600;
}

.trade-cta {
  gap: 8px;
  background:
    linear-gradient(
      160deg,
      color-mix(in srgb, var(--accent-soft) 55%, var(--surface)),
      var(--surface)
    );
}

.trade-cta p {
  margin: 0;
  font-size: 12px;
  color: var(--muted);
  line-height: 1.45;
}

.cta {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  text-decoration: none;
  color: var(--accent-ink);
  background: var(--accent);
  border-radius: var(--r-sm);
  padding: 8px 12px;
  font-size: 13px;
  font-weight: 650;
  width: 100%;
  box-sizing: border-box;
}

.cta:hover {
  filter: brightness(1.05);
}

.is-stale .big-last,
.is-stale .stats-grid dd,
.is-stale .tape tbody {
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
</style>
