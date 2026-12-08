<script setup lang="ts">
import type { Tick } from "../../api/types";
import { formatPrice } from "./format";

defineProps<{
  quote: Tick | null;
  stale: boolean;
}>();
</script>

<template>
  <section class="depth" :class="{ 'is-stale': stale }">
    <header class="depth-head">
      <h3>盘口（一档）</h3>
    </header>
    <div class="depth-body">
      <div class="depth-row ask">
        <span class="depth-side">卖一</span>
        <span class="px">{{ formatPrice(quote?.ask1) }}</span>
        <span class="qty">—</span>
      </div>
      <div class="depth-mid">
        <span class="mid-label">最新</span>
        <span class="mid-px">{{ formatPrice(quote?.last) }}</span>
      </div>
      <div class="depth-row bid">
        <span class="depth-side">买一</span>
        <span class="px">{{ formatPrice(quote?.bid1) }}</span>
        <span class="qty">—</span>
      </div>
    </div>
    <p class="depth-note">挂量与 2–5 档待后端扩展</p>
  </section>
</template>

<style scoped>
.depth {
  border: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  border-radius: var(--r-md);
  background: color-mix(in srgb, var(--surface) 92%, var(--sunken));
  padding: 10px 12px 12px;
  display: grid;
  gap: 8px;
}

.depth-head h3 {
  margin: 0;
  font-size: 12.5px;
  font-weight: 700;
  color: var(--ink-2);
}

.depth-body {
  display: grid;
  gap: 6px;
  font-variant-numeric: tabular-nums;
}

.depth-row {
  display: grid;
  grid-template-columns: 36px 1fr 40px;
  gap: 8px;
  align-items: center;
  font-size: 13px;
  padding: 6px 8px;
  border-radius: var(--r-sm);
}

.depth-row.ask {
  background: color-mix(in srgb, var(--up-soft) 70%, transparent);
}

.depth-row.bid {
  background: color-mix(in srgb, var(--down-soft) 70%, transparent);
}

.depth-row .depth-side {
  color: var(--muted);
  font-size: 12px;
  font-weight: 600;
}

.depth-row .px {
  font-family: var(--font-code);
  font-weight: 700;
  color: var(--ink);
}

.depth-row.ask .px {
  color: var(--up);
}

.depth-row.bid .px {
  color: var(--down);
}

.depth-row .qty {
  text-align: right;
  color: var(--faint);
  font-size: 12px;
}

.depth-mid {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
  padding: 4px 0;
  border-top: 1px dashed var(--rule);
  border-bottom: 1px dashed var(--rule);
}

.mid-label {
  font-size: 11.5px;
  color: var(--muted);
}

.mid-px {
  font-family: var(--font-code);
  font-weight: 750;
  font-size: 15px;
  color: var(--ink);
}

.depth-note {
  margin: 0;
  font-size: 11px;
  color: var(--faint);
}

.is-stale .px,
.is-stale .mid-px {
  opacity: 0.55;
}
</style>
