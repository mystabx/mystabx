<script setup lang="ts">
import { computed } from "vue";
import type { Tick } from "../../api/types";
import {
  formatPct,
  formatPrice,
  formatSigned,
  formatVol,
  preferPrice,
  quoteChange,
} from "../../lib/format";

const props = defineProps<{
  quote: Tick | null;
  sessionBase: number | null;
  sessionHigh: number | null;
  sessionLow: number | null;
  /** Optional avg when exchange字段不可用. */
  avgPrice?: number | null;
  stale?: boolean;
}>();

const chg = computed(() => quoteChange(props.quote, props.sessionBase));
const highPx = computed(() => preferPrice(props.quote?.high, props.sessionHigh));
const lowPx = computed(() => preferPrice(props.quote?.low, props.sessionLow));

const lastCls = computed(() => chg.value.dir);
</script>

<template>
  <div class="cib" :class="{ 'is-stale': stale }" role="group" aria-label="合约行情摘要">
    <div class="cib-item">
      <span class="cib-lbl">最新</span>
      <span class="cib-val" :class="lastCls">{{ formatPrice(quote?.last) }}</span>
    </div>
    <div class="cib-item">
      <span class="cib-lbl">涨跌</span>
      <span class="cib-val" :class="chg.dir">
        {{ formatSigned(chg.abs) }}
        <span class="cib-pct">{{ formatPct(chg.pct) }}</span>
      </span>
    </div>
    <div class="cib-item">
      <span class="cib-lbl">高</span>
      <span class="cib-val up">{{ formatPrice(highPx) }}</span>
    </div>
    <div class="cib-item">
      <span class="cib-lbl">低</span>
      <span class="cib-val dn">{{ formatPrice(lowPx) }}</span>
    </div>
    <div class="cib-item">
      <span class="cib-lbl">成交</span>
      <span class="cib-val">{{ formatVol(quote?.vol) }}</span>
    </div>
    <div class="cib-item">
      <span class="cib-lbl">持仓</span>
      <span class="cib-val">{{ formatVol(quote?.oi) }}</span>
    </div>
    <div class="cib-item">
      <span class="cib-lbl">涨停</span>
      <span class="cib-val up">{{ formatPrice(quote?.limitUp) }}</span>
    </div>
    <div class="cib-item">
      <span class="cib-lbl">跌停</span>
      <span class="cib-val dn">{{ formatPrice(quote?.limitDown) }}</span>
    </div>
    <div class="cib-item">
      <span class="cib-lbl">结算</span>
      <span class="cib-val">{{ formatPrice(quote?.settle) }}</span>
    </div>
    <div v-if="avgPrice != null" class="cib-item">
      <span class="cib-lbl">均价</span>
      <span class="cib-val">{{ formatPrice(avgPrice) }}</span>
    </div>
  </div>
</template>

<style scoped>
.cib {
  display: flex;
  flex-wrap: wrap;
  gap: 2px 12px;
  align-items: baseline;
  font-size: 11px;
  line-height: 1.4;
  contain: layout paint;
}

.cib-item {
  display: inline-flex;
  align-items: baseline;
  gap: 4px;
}

.cib-lbl {
  color: var(--muted);
  font-weight: 550;
}

.cib-val {
  font-family: var(--font-code);
  font-variant-numeric: tabular-nums;
  font-weight: 650;
  color: var(--ink);
}

.cib-pct {
  margin-left: 4px;
}

.cib-val.chg-up,
.cib-val.up {
  color: var(--mx-up);
}

.cib-val.chg-down,
.cib-val.dn {
  color: var(--mx-down);
}

.is-stale .cib-val {
  opacity: 0.55;
}
</style>
