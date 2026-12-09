<script setup lang="ts" generic="T extends Record<string, unknown>">
/**
 * Lightweight BaseGrid with fixed-row virtualization.
 * AG Grid may replace the renderer later; page API stays stable (§6.3 / §12).
 */
import { computed, ref, watch } from "vue";
import type { ColumnDef } from "../../lib/grid/columns";
import { cellAlign } from "../../lib/grid/columns";
import {
  formatPct,
  formatPrice,
  formatVol,
} from "../../lib/format";
import VirtualList from "./VirtualList.vue";

const props = withDefaults(
  defineProps<{
    rows: T[];
    rowKey: keyof T | ((row: T) => string | number);
    columns: ColumnDef<T>[];
    loading?: boolean;
    error?: string | null;
    height?: number;
    density?: "compact" | "comfortable";
    emptyText?: string;
    virtual?: boolean;
    rowHeight?: number;
    overscan?: number;
  }>(),
  {
    loading: false,
    error: null,
    height: 320,
    density: "compact",
    emptyText: "暂无数据",
    virtual: true,
    rowHeight: 32,
    overscan: 6,
  },
);

const emit = defineEmits<{
  rowClick: [row: T];
  selectionChange: [keys: Array<string | number>];
  sortChange: [payload: { key: string; dir: "asc" | "desc" | null }];
  visibleRangeChange: [range: { start: number; end: number }];
  retry: [];
}>();

const selected = ref<Array<string | number>>([]);
const sortKey = ref<string | null>(null);
const sortDir = ref<"asc" | "desc" | null>(null);

function keyOf(row: T): string | number {
  if (typeof props.rowKey === "function") return props.rowKey(row);
  return row[props.rowKey] as string | number;
}

function formatCell(row: T, col: ColumnDef<T>): string {
  const raw = row[col.key as keyof T];
  if (raw == null || raw === "") return "—";
  const n = typeof raw === "number" ? raw : Number(raw);
  switch (col.format) {
    case "price":
      return formatPrice(Number.isFinite(n) ? n : null);
    case "qty":
      return formatVol(Number.isFinite(n) ? n : null);
    case "percent":
      return formatPct(Number.isFinite(n) ? n : null);
    case "money":
      return Number.isFinite(n)
        ? n.toLocaleString("zh-CN", { minimumFractionDigits: 2, maximumFractionDigits: 2 })
        : "—";
    default:
      return String(raw);
  }
}

const sortedRows = computed(() => {
  if (!sortKey.value || !sortDir.value) return props.rows;
  const key = sortKey.value;
  const dir = sortDir.value === "asc" ? 1 : -1;
  return [...props.rows].sort((a, b) => {
    const av = a[key as keyof T];
    const bv = b[key as keyof T];
    if (av == null && bv == null) return 0;
    if (av == null) return 1;
    if (bv == null) return -1;
    if (av < bv) return -1 * dir;
    if (av > bv) return 1 * dir;
    return 0;
  });
});

function onHeaderClick(col: ColumnDef<T>) {
  if (!col.sortable) return;
  const key = String(col.key);
  if (sortKey.value !== key) {
    sortKey.value = key;
    sortDir.value = "asc";
  } else if (sortDir.value === "asc") {
    sortDir.value = "desc";
  } else {
    sortKey.value = null;
    sortDir.value = null;
  }
  emit("sortChange", {
    key,
    dir: sortDir.value === "asc" || sortDir.value === "desc" ? sortDir.value : null,
  });
}

function onRowClick(row: T) {
  const k = keyOf(row);
  selected.value = [k];
  emit("selectionChange", selected.value);
  emit("rowClick", row);
}

watch(
  () => props.rows,
  () => {
    /* row-level updates expected via shallow replace of changed keys by caller */
  },
);
</script>

<template>
  <div class="mx-base-grid" :class="[`density-${density}`]" :style="{ height: `${height}px` }">
    <div v-if="$slots.toolbar" class="mx-base-grid__toolbar">
      <slot name="toolbar" />
    </div>

    <div v-if="loading" class="mx-base-grid__status">加载中…</div>
    <div v-else-if="error" class="mx-base-grid__status err" role="alert">
      <span>{{ error }}</span>
      <button type="button" class="mx-base-grid__retry" aria-label="重试" @click="emit('retry')">
        重试
      </button>
    </div>
    <template v-else>
      <div class="mx-base-grid__head" role="row">
        <div
          v-for="col in columns"
          :key="String(col.key)"
          class="mx-base-grid__cell head"
          :class="[`align-${col.align || cellAlign(col.format)}`, { sortable: col.sortable }]"
          :style="col.width ? { width: `${col.width}px`, flex: '0 0 auto' } : undefined"
          role="columnheader"
          @click="onHeaderClick(col)"
        >
          {{ col.title }}
          <span v-if="sortKey === String(col.key)" class="sort-mark">
            {{ sortDir === "asc" ? "↑" : "↓" }}
          </span>
        </div>
        <div v-if="$slots.actions" class="mx-base-grid__cell head align-right actions">操作</div>
      </div>

      <VirtualList
        v-if="sortedRows.length"
        class="mx-base-grid__body"
        :items="sortedRows"
        :item-key="(row, i) => keyOf(row) ?? i"
        :virtual="virtual"
        :row-height="rowHeight"
        :overscan="overscan"
        @visible-range-change="emit('visibleRangeChange', $event)"
      >
        <template #default="{ item }">
          <div
            class="mx-base-grid__row"
            role="row"
            :aria-selected="selected.includes(keyOf(item))"
            @click="onRowClick(item)"
          >
            <div
              v-for="col in columns"
              :key="String(col.key)"
              class="mx-base-grid__cell"
              :class="`align-${col.align || cellAlign(col.format)}`"
              :style="col.width ? { width: `${col.width}px`, flex: '0 0 auto' } : undefined"
              role="cell"
            >
              {{ formatCell(item, col) }}
            </div>
            <div v-if="$slots.actions" class="mx-base-grid__cell align-right actions" role="cell">
              <slot name="actions" :row="item" />
            </div>
          </div>
        </template>
      </VirtualList>

      <div v-else class="mx-base-grid__status">
        <slot name="empty">{{ emptyText }}</slot>
      </div>
    </template>
  </div>
</template>

<style scoped>
.mx-base-grid {
  display: flex;
  flex-direction: column;
  min-height: 0;
  border: 1px solid var(--mx-border, var(--rule));
  background: var(--mx-panel, var(--surface));
  contain: layout paint;
  font-size: 12px;
}

.mx-base-grid__toolbar {
  padding: 4px 6px;
  border-bottom: 1px solid color-mix(in srgb, var(--mx-border, var(--rule)) 80%, transparent);
  flex-shrink: 0;
}

.mx-base-grid__head,
.mx-base-grid__row {
  display: flex;
  width: 100%;
  align-items: center;
  box-sizing: border-box;
}

.mx-base-grid__head {
  flex-shrink: 0;
  border-bottom: 1px solid color-mix(in srgb, var(--mx-border, var(--rule)) 80%, transparent);
  background: color-mix(in srgb, var(--mx-panel, var(--surface)) 92%, var(--mx-bg, var(--sunken)));
  font-weight: 650;
  color: var(--mx-muted, var(--muted));
  height: var(--mx-row-height, 32px);
}

.mx-base-grid__body {
  flex: 1;
  min-height: 0;
}

.mx-base-grid__row {
  height: 100%;
  border-bottom: 1px solid color-mix(in srgb, var(--mx-border, var(--rule)) 40%, transparent);
  cursor: pointer;
  color: var(--mx-text, var(--ink));
  font-variant-numeric: tabular-nums;
  font-family: var(--font-code);
}

.mx-base-grid__row:hover {
  background: color-mix(in srgb, var(--mx-accent) 8%, transparent);
}

.mx-base-grid__row[aria-selected="true"] {
  background: color-mix(in srgb, var(--mx-accent) 14%, transparent);
}

.mx-base-grid__cell {
  flex: 1 1 0;
  min-width: 0;
  padding: 0 8px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.mx-base-grid__cell.align-left {
  text-align: left;
}

.mx-base-grid__cell.align-right {
  text-align: right;
}

.mx-base-grid__cell.align-center {
  text-align: center;
}

.mx-base-grid__cell.sortable {
  cursor: pointer;
}

.mx-base-grid__cell.actions {
  flex: 0 0 72px;
}

.sort-mark {
  margin-left: 2px;
  font-size: 10px;
}

.mx-base-grid__status {
  flex: 1;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
  color: var(--mx-muted, var(--muted));
  min-height: 80px;
}

.mx-base-grid__status.err {
  color: var(--mx-warn);
}

.mx-base-grid__retry {
  appearance: none;
  border: 1px solid var(--mx-border, var(--rule));
  background: var(--mx-bg, var(--surface));
  color: var(--mx-text, var(--ink));
  border-radius: 4px;
  padding: 2px 8px;
  font-size: 11px;
  font-weight: 650;
  cursor: pointer;
}

.mx-base-grid__retry:focus-visible {
  outline: 2px solid var(--mx-accent);
  outline-offset: 1px;
}

.density-comfortable .mx-base-grid__head,
.density-comfortable :deep(.mx-virtual-list__row) {
  --mx-row-height: 36px;
}
</style>
