<script setup lang="ts">
import { computed, ref, watch } from "vue";
import type { Tick } from "../../api/types";
import { instrumentName } from "../../data/instruments.stub";
import type { TimeframeId } from "./chartBars";
import PriceChart from "./PriceChart.vue";
import {
  formatPct,
  formatPrice,
  formatSigned,
  formatTickTime,
  formatVol,
  sessionChange,
  spread,
} from "./format";

const props = defineProps<{
  inst: string;
  quote: Tick | null;
  ticks: Tick[];
  priceSeries: number[];
  sessionBase: number | null;
  cornMain: string;
  stale: boolean;
  loading: boolean;
  inWatchlist: boolean;
  emptyWatchlist: boolean;
}>();

const emit = defineEmits<{
  "add-to-watchlist": [];
}>();

const timeframe = ref<TimeframeId>("1m");
const flash = ref(false);
const prevLast = ref<number | null>(null);

const name = computed(() => (props.inst ? instrumentName(props.inst) : "—"));
const isMain = computed(
  () =>
    Boolean(props.cornMain) &&
    props.inst.toLowerCase() === props.cornMain.toLowerCase(),
);

const chg = computed(() =>
  sessionChange(props.quote?.last, props.sessionBase),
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
        <div class="qb-title">
          <h2>
            <span class="qb-code">{{ inst || "—" }}</span>
            <span class="qb-name">{{ name }}</span>
            <span v-if="isMain" class="qb-main">主力</span>
          </h2>
          <p v-if="!inWatchlist && inst" class="qb-temp">
            未在自选 ·
            <button type="button" class="qb-link" @click="emit('add-to-watchlist')">
              加入自选
            </button>
          </p>
        </div>

        <div class="qb-price-block">
          <div
            class="qb-last"
            :class="[lastCls, { flash }]"
            @animationend="flash = false"
          >
            {{ formatPrice(quote?.last) }}
          </div>
          <div class="qb-chg" :class="chg.dir">
            <span>{{ formatSigned(chg.abs) }}</span>
            <span>{{ formatPct(chg.pct) }}</span>
            <span v-if="chg.abs != null" class="qb-chg-tip">较进入</span>
          </div>
        </div>
      </header>

      <dl class="qb-strip">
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
          <dt>成交量</dt>
          <dd>{{ formatVol(quote?.vol) }}</dd>
        </div>
        <div>
          <dt>时间</dt>
          <dd>{{ formatTickTime(quote?.ts) }}</dd>
        </div>
      </dl>

      <p v-if="stale" class="qb-stale-tip">数据可能过期</p>
      <p v-else-if="inst && !quote" class="qb-wait">等待行情…</p>

      <PriceChart
        :inst="inst"
        :quote="quote"
        :ticks="ticks"
        :price-series="priceSeries"
        :timeframe="timeframe"
        @update:timeframe="timeframe = $event"
      />
    </template>
  </section>
</template>

<style scoped>
.qb {
  display: flex;
  flex-direction: column;
  min-height: 0;
  border: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  border-radius: var(--r-sm);
  background: color-mix(in srgb, var(--surface) 94%, var(--sunken));
  padding: 10px 12px 12px;
  gap: 8px;
}

.qb-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
}

.qb-title h2 {
  margin: 0;
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 8px;
  font-size: 0.98rem;
}

.qb-code {
  font-family: var(--font-code);
  font-weight: 700;
  letter-spacing: -0.02em;
}

.qb-name {
  font-family: var(--font-ui);
  font-weight: 600;
  color: var(--ink-2);
  font-size: 0.9rem;
}

.qb-main {
  font-size: 10.5px;
  font-weight: 700;
  color: var(--warn);
  border: 1px solid color-mix(in srgb, var(--warn) 40%, var(--rule));
  background: var(--warn-soft);
  border-radius: 999px;
  padding: 1px 7px;
}

.qb-temp {
  margin: 4px 0 0;
  font-size: 11.5px;
  color: var(--muted);
}

.qb-link {
  border: none;
  background: transparent;
  color: var(--accent);
  font-weight: 650;
  cursor: pointer;
  padding: 0;
}

.qb-price-block {
  display: flex;
  align-items: flex-end;
  gap: 12px;
}

.qb-last {
  font-family: var(--font-display);
  font-size: clamp(1.7rem, 3.2vw, 2.2rem);
  font-weight: 700;
  letter-spacing: -0.03em;
  font-variant-numeric: tabular-nums;
  line-height: 1;
  color: var(--ink);
}

.qb-last.chg-up,
.qb-chg.chg-up {
  color: var(--down);
}

.qb-last.chg-down,
.qb-chg.chg-down {
  color: var(--up);
}

.qb-last.flash {
  animation: price-flash 0.45s ease;
}

.qb-chg {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
  align-items: baseline;
  font-size: 13px;
  font-weight: 700;
  font-variant-numeric: tabular-nums;
  font-family: var(--font-code);
  padding-bottom: 2px;
  color: var(--ink-2);
}

.qb-chg-tip {
  font-size: 10px;
  font-weight: 600;
  color: var(--faint);
  font-family: var(--font-ui);
}

.qb-strip {
  margin: 0;
  display: grid;
  grid-template-columns: repeat(5, minmax(0, 1fr));
  gap: 6px 10px;
  padding: 6px 0;
  border-top: 1px solid color-mix(in srgb, var(--rule) 70%, transparent);
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 70%, transparent);
}

.qb-strip > div {
  display: grid;
  gap: 1px;
  min-width: 0;
}

.qb-strip dt {
  font-size: 10.5px;
  color: var(--muted);
  font-weight: 550;
}

.qb-strip dd {
  margin: 0;
  font-size: 13px;
  font-weight: 650;
  font-variant-numeric: tabular-nums;
  font-family: var(--font-code);
  color: var(--ink);
}

.qb-strip dd.bid {
  color: var(--down);
}

.qb-strip dd.ask {
  color: var(--up);
}

.qb-stale-tip,
.qb-wait {
  margin: 0;
  font-size: 12px;
  color: var(--warn);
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
.is-stale .qb-strip dd {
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

@media (max-width: 700px) {
  .qb-strip {
    grid-template-columns: repeat(3, minmax(0, 1fr));
  }
}
</style>
