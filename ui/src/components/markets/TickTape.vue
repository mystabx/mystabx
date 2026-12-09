<script setup lang="ts">
import { computed } from "vue";
import type { Tick } from "../../api/types";
import { formatPrice, formatTickTime, formatVol, tickDir } from "../../lib/format";
import VirtualList from "../base/VirtualList.vue";

const props = withDefaults(
  defineProps<{
    ticks: Tick[];
    paused: boolean;
    stale: boolean;
    /** Ring-buffer display cap (guide §6.6). */
    bufferSize?: number;
    virtual?: boolean;
    rowHeight?: number;
    overscan?: number;
  }>(),
  {
    bufferSize: 500,
    virtual: true,
    rowHeight: 22,
    overscan: 6,
  },
);

const emit = defineEmits<{
  "update:paused": [value: boolean];
  clear: [];
}>();

const rows = computed(() => {
  const cap = Math.max(1, props.bufferSize);
  return props.ticks.length > cap ? props.ticks.slice(0, cap) : props.ticks;
});

function rowDir(t: Tick, prev: Tick | undefined) {
  return tickDir(t.last, prev?.last ?? t.bid1 ?? undefined);
}

function rowKey(t: Tick, i: number) {
  return `${t.seq ?? i}-${t.ts ?? i}`;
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

    <div class="tape-cols" aria-hidden="true">
      <span>时间</span>
      <span>价</span>
      <span>量</span>
    </div>

    <VirtualList
      v-if="rows.length"
      class="tape-list"
      :items="rows"
      :item-key="rowKey"
      :virtual="virtual"
      :row-height="rowHeight"
      :overscan="overscan"
    >
      <template #default="{ item, index }">
        <div class="tape-row" :class="rowDir(item, rows[index + 1])">
          <span>{{ formatTickTime(item.ts) }}</span>
          <span class="px">{{ formatPrice(item.last) }}</span>
          <span>{{ formatVol(item.vol) }}</span>
        </div>
      </template>
    </VirtualList>
    <div v-else class="tape-empty">暂无 tick</div>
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
  contain: layout paint;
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

.tape-btn:focus-visible {
  outline: 2px solid var(--mx-accent);
  outline-offset: 1px;
}

.tape-cols {
  display: grid;
  grid-template-columns: 1fr 1fr 0.7fr;
  gap: 4px;
  padding: 2px 3px;
  font-size: 10px;
  font-weight: 600;
  color: var(--muted);
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 80%, transparent);
  flex-shrink: 0;
}

.tape-cols span:nth-child(2),
.tape-cols span:nth-child(3) {
  text-align: right;
}

.tape-list {
  flex: 1;
  min-height: 0;
}

.tape-row {
  display: grid;
  grid-template-columns: 1fr 1fr 0.7fr;
  gap: 4px;
  width: 100%;
  padding: 0 3px;
  font-size: 10.5px;
  font-variant-numeric: tabular-nums;
  font-family: var(--font-code);
  color: var(--ink-2);
  box-sizing: border-box;
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 35%, transparent);
}

.tape-row span:nth-child(2),
.tape-row span:nth-child(3) {
  text-align: right;
}

.tape-row.chg-up .px {
  color: var(--mx-up);
}

.tape-row.chg-down .px {
  color: var(--mx-down);
}

.tape-empty {
  flex: 1;
  display: flex;
  align-items: center;
  justify-content: center;
  color: var(--muted);
  font-size: 12px;
  padding: 14px 8px;
}

.is-paused .tape-head h3::after {
  content: " · 已暂停";
  color: var(--warn);
  font-weight: 600;
}

.is-stale .tape-list {
  opacity: 0.55;
}
</style>
