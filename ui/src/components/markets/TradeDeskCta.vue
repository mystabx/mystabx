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
      <h3>下单</h3>
      <span class="cta-note">行情页不下单 · 跳转交易台</span>
    </header>

    <div class="cta-fields" aria-hidden="true">
      <div class="cta-field">
        <span class="lbl">价格</span>
        <div class="cta-stepper">
          <span class="step">−</span>
          <span class="cta-input">{{ last }}</span>
          <span class="step">+</span>
        </div>
      </div>
      <div class="cta-field">
        <span class="lbl">数量</span>
        <div class="cta-stepper">
          <span class="step">−</span>
          <span class="cta-input muted">1</span>
          <span class="step">+</span>
        </div>
      </div>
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
      买入 · 去交易台
    </RouterLink>
    <p class="cta-hint">仅跳转并带入合约，不在此页提交委托</p>
  </section>
</template>

<style scoped>
.cta {
  border: none;
  border-radius: 0;
  background: transparent;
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
  font-size: 11.5px;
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
  gap: 6px;
}

.cta-field {
  display: grid;
  gap: 2px;
}

.cta-field .lbl {
  font-size: 10px;
  color: var(--muted);
  font-weight: 600;
}

.cta-stepper {
  display: grid;
  grid-template-columns: 26px 1fr 26px;
  align-items: stretch;
  border: 1px solid var(--rule);
  border-radius: 4px;
  background: var(--sunken);
  overflow: hidden;
}

.cta-stepper .step {
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 13px;
  font-weight: 700;
  color: var(--muted);
  background: color-mix(in srgb, var(--surface-2) 70%, transparent);
  border-right: 1px solid color-mix(in srgb, var(--rule) 80%, transparent);
  user-select: none;
}

.cta-stepper .step:last-child {
  border-right: none;
  border-left: 1px solid color-mix(in srgb, var(--rule) 80%, transparent);
}

.cta-input {
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 5px 4px;
  font-family: var(--font-code);
  font-size: 12px;
  font-weight: 650;
  color: var(--ink);
  font-variant-numeric: tabular-nums;
  text-align: center;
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
  border-radius: 3px;
  font-size: 11px;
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
  font-size: 10px;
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
  border-radius: 4px;
  padding: 9px 12px;
  font-size: 13px;
  font-weight: 750;
  letter-spacing: 0.02em;
}

.cta-btn:hover {
  filter: brightness(1.06);
}

.cta-hint {
  margin: 0;
  font-size: 10px;
  color: var(--faint);
  text-align: center;
  line-height: 1.3;
}
</style>
