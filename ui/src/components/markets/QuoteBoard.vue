<script setup lang="ts">
import { computed, ref, watch } from "vue";
import { RouterLink } from "vue-router";
import type { Tick } from "../../api/types";
import { instrumentName } from "../../data/instruments.stub";
import { formatPrice, formatTickTime, formatVol, spread } from "./format";

const props = defineProps<{
  inst: string;
  quote: Tick | null;
  cornMain: string;
  stale: boolean;
  loading: boolean;
  inWatchlist: boolean;
  emptyWatchlist: boolean;
}>();

const emit = defineEmits<{
  "add-to-watchlist": [];
}>();

const flash = ref(false);
const prevLast = ref<number | null>(null);

const name = computed(() => (props.inst ? instrumentName(props.inst) : "—"));
const isMain = computed(
  () =>
    Boolean(props.cornMain) &&
    props.inst.toLowerCase() === props.cornMain.toLowerCase(),
);

const lastCls = computed(() => {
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
        <RouterLink
          class="qb-trade"
          :to="{ name: 'backend-trading', query: inst ? { inst } : {} }"
        >
          去交易台 →
        </RouterLink>
      </header>

      <div class="qb-price-row">
        <div
          class="qb-last"
          :class="[lastCls, { flash }]"
          @animationend="flash = false"
        >
          {{ formatPrice(quote?.last) }}
        </div>
        <div class="qb-chg">
          <span class="lbl">涨跌</span>
          <span class="val">— / —</span>
        </div>
      </div>

      <dl class="qb-grid">
        <div>
          <dt>买一</dt>
          <dd>{{ formatPrice(quote?.bid1) }}</dd>
        </div>
        <div>
          <dt>卖一</dt>
          <dd>{{ formatPrice(quote?.ask1) }}</dd>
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
      <p
        v-else-if="inst && !quote"
        class="qb-wait"
      >
        等待行情…
      </p>

      <div class="qb-chart" role="img" aria-label="分时与K线占位">
        <p class="qb-chart-title">分时 / K 线</p>
        <p class="qb-chart-hint">
          v1 占位。后续接入历史 bar 接口或由 tick 聚合。
        </p>
      </div>
    </template>
  </section>
</template>

<style scoped>
.qb {
  display: flex;
  flex-direction: column;
  min-height: 0;
  border: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  border-radius: var(--r-md);
  background: color-mix(in srgb, var(--surface) 94%, var(--sunken));
  padding: 14px 16px 16px;
  gap: 12px;
}

.qb-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 12px;
}

.qb-title h2 {
  margin: 0;
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 8px;
  font-size: 1.05rem;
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
  font-size: 0.95rem;
}

.qb-main {
  font-size: 11px;
  font-weight: 700;
  color: var(--warn);
  border: 1px solid color-mix(in srgb, var(--warn) 40%, var(--rule));
  background: var(--warn-soft);
  border-radius: 999px;
  padding: 1px 7px;
}

.qb-temp {
  margin: 6px 0 0;
  font-size: 12px;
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

.qb-trade {
  flex-shrink: 0;
  text-decoration: none;
  color: var(--accent-ink);
  background: var(--accent);
  border-radius: var(--r-sm);
  padding: 6px 12px;
  font-size: 12.5px;
  font-weight: 650;
}

.qb-trade:hover {
  filter: brightness(1.05);
}

.qb-price-row {
  display: flex;
  align-items: flex-end;
  gap: 16px;
  flex-wrap: wrap;
}

.qb-last {
  font-family: var(--font-display);
  font-size: clamp(2rem, 4vw, 2.6rem);
  font-weight: 700;
  letter-spacing: -0.03em;
  font-variant-numeric: tabular-nums;
  line-height: 1;
  color: var(--ink);
}

.qb-last.chg-up {
  /* 国内期货：红涨 */
  color: var(--down);
}

.qb-last.chg-down {
  /* 绿跌 */
  color: var(--up);
}

.qb-last.flash {
  animation: price-flash 0.45s ease;
}

.qb-chg {
  display: grid;
  gap: 2px;
  font-size: 12.5px;
  color: var(--muted);
  padding-bottom: 4px;
}

.qb-chg .val {
  font-weight: 650;
  color: var(--ink-2);
  font-variant-numeric: tabular-nums;
}

.qb-grid {
  margin: 0;
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(88px, 1fr));
  gap: 10px 14px;
}

.qb-grid > div {
  display: grid;
  gap: 2px;
}

.qb-grid dt {
  font-size: 11.5px;
  color: var(--muted);
  font-weight: 550;
}

.qb-grid dd {
  margin: 0;
  font-size: 14px;
  font-weight: 650;
  font-variant-numeric: tabular-nums;
  font-family: var(--font-code);
  color: var(--ink);
}

.qb-stale-tip,
.qb-wait {
  margin: 0;
  font-size: 12.5px;
  color: var(--warn);
}

.qb-wait {
  color: var(--muted);
}

.qb-chart {
  margin-top: auto;
  min-height: 160px;
  border: 1px dashed color-mix(in srgb, var(--rule-strong) 80%, transparent);
  border-radius: var(--r-md);
  background:
    linear-gradient(
      180deg,
      color-mix(in srgb, var(--surface-2) 70%, transparent),
      transparent
    ),
    var(--wm-tile);
  display: grid;
  place-content: center;
  text-align: center;
  gap: 4px;
  padding: 20px;
}

.qb-chart-title {
  margin: 0;
  font-weight: 700;
  font-size: 13px;
  color: var(--ink-2);
}

.qb-chart-hint {
  margin: 0;
  font-size: 12px;
  color: var(--muted);
  max-width: 28ch;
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
.is-stale .qb-grid dd {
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
