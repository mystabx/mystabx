<script setup lang="ts">
import type { Tick } from "../../api/types";
import { formatPrice, formatTickTime, formatVol, tickDir } from "../../lib/format";

defineProps<{
  ticks: Tick[];
  paused: boolean;
  stale: boolean;
}>();

const emit = defineEmits<{
  "update:paused": [value: boolean];
  clear: [];
}>();

function rowDir(t: Tick, prev: Tick | undefined) {
  return tickDir(t.last, prev?.last ?? t.bid1 ?? undefined);
}
</script>

<template>
  <section class="tape" :class="{ 'is-stale': stale, 'is-paused': paused }">
    <header class="tape-head">
      <h3>成交明细</h3>
      <div class="tape-actions">
        <button
          type="button"
          class="tape-btn"
          :aria-label="paused ? '继续成交明细' : '暂停成交明细'"
          @click="emit('update:paused', !paused)"
        >
          {{ paused ? "继续" : "暂停" }}
        </button>
        <button
          type="button"
          class="tape-btn"
          aria-label="清空成交明细"
          @click="emit('clear')"
        >
          清空
        </button>
      </div>
    </header>

    <div class="tape-table-wrap">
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
            <td colspan="3" class="empty">暂无 tick</td>
          </tr>
          <tr
            v-for="(t, i) in ticks"
            :key="`${t.seq ?? i}-${t.ts ?? i}`"
            :class="rowDir(t, ticks[i + 1])"
          >
            <td>{{ formatTickTime(t.ts) }}</td>
            <td class="px">{{ formatPrice(t.last) }}</td>
            <td>{{ formatVol(t.vol) }}</td>
          </tr>
        </tbody>
      </table>
    </div>
  </section>
</template>

<style scoped>
.tape {
  border: none;
  border-radius: 0;
  background: transparent;
  padding: 6px 8px 4px;
  display: flex;
  flex-direction: column;
  min-height: 0;
  flex: 1;
}

.tape-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  margin-bottom: 2px;
  flex-shrink: 0;
}

.tape-head h3 {
  margin: 0;
  font-size: 11.5px;
  font-weight: 700;
  color: var(--ink-2);
}

.tape-actions {
  display: flex;
  gap: 4px;
}

.tape-btn {
  border: 1px solid var(--rule);
  background: var(--surface);
  color: var(--ink-2);
  border-radius: 4px;
  padding: 1px 6px;
  font-size: 11px;
  font-weight: 600;
  cursor: pointer;
}

.tape-btn:hover {
  border-color: var(--rule-strong);
}

.tape-table-wrap {
  overflow: auto;
  flex: 1;
  min-height: 0;
}

table {
  width: 100%;
  border-collapse: collapse;
  font-size: 10.5px;
  font-variant-numeric: tabular-nums;
}

th,
td {
  padding: 2px 3px;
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
  font-size: 10px;
}

td {
  color: var(--ink-2);
  font-family: var(--font-code);
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 35%, transparent);
}

tr.chg-up td.px {
  color: var(--mx-up);
}

tr.chg-down td.px {
  color: var(--mx-down);
}

td.empty {
  text-align: center;
  color: var(--muted);
  font-family: var(--font-ui);
  padding: 14px 8px;
}

.is-paused .tape-head h3::after {
  content: " · 已暂停";
  color: var(--warn);
  font-weight: 600;
}

.is-stale tbody {
  opacity: 0.55;
}
</style>
