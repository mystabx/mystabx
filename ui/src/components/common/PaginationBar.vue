<script setup lang="ts">
const props = withDefaults(
  defineProps<{
    page: number
    pageSize: number
    total: number
    pageCount: number
    pageSizes?: number[]
  }>(),
  { pageSizes: () => [10, 30, 50, 100] },
)

const emit = defineEmits<{
  'update:page': [number]
  'update:pageSize': [number]
}>()

function prev() {
  if (props.page > 1) emit('update:page', props.page - 1)
}
function next() {
  if (props.page < props.pageCount) emit('update:page', props.page + 1)
}
function onSize(e: Event) {
  const v = Number((e.target as HTMLSelectElement).value)
  emit('update:pageSize', v)
}
</script>

<template>
  <div class="pagination-bar" role="navigation" aria-label="分页">
    <span class="meta">共 {{ total }} 条</span>
    <label class="size">
      每页
      <select class="select size-select" :value="pageSize" @change="onSize">
        <option v-for="s in pageSizes" :key="s" :value="s">{{ s }}</option>
      </select>
      条
    </label>
    <div class="pager">
      <button class="btn btn-ghost btn-sm" type="button" :disabled="page <= 1" @click="prev">上一页</button>
      <span class="page-indicator">{{ page }} / {{ pageCount }}</span>
      <button class="btn btn-ghost btn-sm" type="button" :disabled="page >= pageCount" @click="next">下一页</button>
    </div>
  </div>
</template>

<style scoped>
.pagination-bar {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  flex-wrap: wrap;
  gap: 12px;
  margin: 0;
  padding: 8px 2px;
  color: var(--text-3);
  font-size: 12px;
}
.meta { margin-right: auto; }
.size { display: inline-flex; align-items: center; gap: 6px; }
.size-select {
  width: auto;
  min-width: 64px;
  height: 28px;
  padding: 0 8px;
}
.pager { display: inline-flex; align-items: center; gap: 8px; }
.page-indicator {
  min-width: 52px;
  text-align: center;
  color: var(--text-2);
  font-variant-numeric: tabular-nums;
}
.btn:disabled { opacity: 0.45; cursor: not-allowed; }
</style>
