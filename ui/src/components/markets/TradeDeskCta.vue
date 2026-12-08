<script setup lang="ts">
import { computed } from "vue";
import { RouterLink } from "vue-router";
import type { Tick } from "../../api/types";
import { formatPrice } from "./format";

const props = defineProps<{
  inst: string;
  quote: Tick | null;
}>();

const bid = computed(() => formatPrice(props.quote?.bid1));
const ask = computed(() => formatPrice(props.quote?.ask1));
const last = computed(() => formatPrice(props.quote?.last));
</script>

<template>
  <section class="cta">
    <header class="cta-head">
      <h3>快捷交易</h3>
      <span class="cta-note">行情页不下单</span>
    </header>

    <div class="cta-fields" aria-hidden="true">
      <label>
        <span>价格</span>
        <div class="cta-input">{{ last }}</div>
      </label>
      <label>
        <span>数量</span>
        <div class="cta-input muted">1</div>
      </label>
    </div>

    <div class="cta-sides">
      <div class="cta-side bid">
        <span class="lbl">买一</span>
        <span class="px">{{ bid }}</span>
      </div>
      <div class="cta-side ask">
        <span class="lbl">卖一</span>
        <span class="px">{{ ask }}</span>
      </div>
    </div>

    <RouterLink
      class="cta-btn"
      :to="{ name: 'backend-trading', query: inst ? { inst } : {} }"
    >
      去交易台下单 →
    </RouterLink>
    <p class="cta-hint">仅跳转并带入合约，不在此页提交委托</p>
  </section>
</template>

<style scoped>
.cta {
  border: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  border-radius: var(--r-sm);
  background: color-mix(in srgb, var(--surface) 92%, var(--sunken));
  padding: 8px 10px 8px;
  display: grid;
  gap: 6px;
}

.cta-head {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 8px;
}

.cta-head h3 {
  margin: 0;
  font-size: 12px;
  font-weight: 700;
  color: var(--ink-2);
}

.cta-note {
  font-size: 10px;
  color: var(--faint);
  font-weight: 600;
}

.cta-fields {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 5px;
}

.cta-fields label {
  display: grid;
  gap: 2px;
  font-size: 10.5px;
  color: var(--muted);
  font-weight: 600;
}

.cta-input {
  border: 1px solid var(--rule);
  background: var(--sunken);
  border-radius: 4px;
  padding: 4px 8px;
  font-family: var(--font-code);
  font-size: 12px;
  font-weight: 650;
  color: var(--ink);
  font-variant-numeric: tabular-nums;
}

.cta-input.muted {
  color: var(--muted);
}

.cta-sides {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 5px;
}

.cta-side {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 3px 8px;
  border-radius: 4px;
  font-size: 11.5px;
}

.cta-side.bid {
  background: color-mix(in srgb, var(--down-soft) 75%, transparent);
}

.cta-side.ask {
  background: color-mix(in srgb, var(--up-soft) 75%, transparent);
}

.cta-side .lbl {
  color: var(--muted);
  font-weight: 600;
  font-size: 10.5px;
}

.cta-side.bid .px {
  color: var(--down);
  font-family: var(--font-code);
  font-weight: 700;
}

.cta-side.ask .px {
  color: var(--up);
  font-family: var(--font-code);
  font-weight: 700;
}

.cta-btn {
  display: block;
  text-align: center;
  text-decoration: none;
  color: var(--accent-ink);
  background: var(--accent);
  border-radius: var(--r-sm);
  padding: 7px 12px;
  font-size: 12.5px;
  font-weight: 700;
}

.cta-btn:hover {
  filter: brightness(1.06);
}

.cta-hint {
  margin: 0;
  font-size: 10px;
  color: var(--faint);
  text-align: center;
}
</style>
