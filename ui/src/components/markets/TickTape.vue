<script setup lang="ts">
import type { Tick } from "../../api/types";
import { formatPrice, formatTickTime, formatVol } from "./format";

defineProps<{
  ticks: Tick[];
  paused: boolean;
  stale: boolean;
}>();

const emit = defineEmits<{
  "update:paused": [value: boolean];
  clear: [];
}>();
</script>

<template>
  <section class="tape" :class="{ 'is-stale': stale, 'is-paused': paused }">
    <header class="tape-head">
      <h3>Tick 流水</h3>
      <div class="tape-actions">
        <button
          type="button"
          class="tape-btn"
          @click="emit('update:paused', !paused)"
        >
          {{ paused ? "▶ 继续" : "⏸ 暂停" }}
        </button>
        <button type="button" class="tape-btn" @click="emit('clear')">清空</button>
      </div>
    </header>

    <div class="tape-table-wrap">
      <table>
        <thead>
          <tr>
            <th>时间</th>
            <th>最新</th>
            <th>买一</th>
            <th>卖一</th>
            <th>量</th>
            <th>seq</th>
          </tr>
        </thead>
        <tbody>
          <tr v-if="!ticks.length">
            <td colspan="6" class="empty">暂无 tick</td>
          </tr>
          <tr v-for="(t, i) in ticks" :key="`${t.seq ?? i}-${t.ts ?? i}`">
            <td>{{ formatTickTime(t.ts) }}</td>
            <td>{{ formatPrice(t.last) }}</td>
            <td>{{ formatPrice(t.bid1) }}</td>
            <td>{{ formatPrice(t.ask1) }}</td>
            <td>{{ formatVol(t.vol) }}</td>
            <td class="seq">{{ t.seq ?? "—" }}</td>
          </tr>
        </tbody>
      </table>
    </div>
  </section>
</template>

<style scoped>
.tape {
  border: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  border-radius: var(--r-md);
  background: color-mix(in srgb, var(--surface) 92%, var(--sunken));
  padding: 10px 10px 8px;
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
  margin-bottom: 6px;
}

.tape-head h3 {
  margin: 0;
  font-size: 12.5px;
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
  border-radius: var(--r-sm);
  padding: 2px 7px;
  font-size: 11.5px;
  font-weight: 600;
  cursor: pointer;
}

.tape-btn:hover {
  border-color: var(--rule-strong);
}

.tape-table-wrap {
  overflow: auto;
  min-height: 120px;
  max-height: 280px;
}

table {
  width: 100%;
  border-collapse: collapse;
  font-size: 11.5px;
  font-variant-numeric: tabular-nums;
}

th,
td {
  padding: 4px 4px;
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

td.seq {
  color: var(--faint);
}

td.empty {
  text-align: center;
  color: var(--muted);
  font-family: var(--font-ui);
  padding: 18px 8px;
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
