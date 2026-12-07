<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useAdminStore } from '@/stores/admin'
import type { AuditLog } from '@/shared/types/admin'
import ModalDialog from '@/components/common/ModalDialog.vue'
import PaginationBar from '@/components/common/PaginationBar.vue'
import { usePagination } from '@/shared/usePagination'

const admin = useAdminStore()
const q = ref('')
const resultFilter = ref<'全部' | 'success' | 'denied' | 'error'>('全部')
const detail = ref<AuditLog | null>(null)

const filtered = computed(() =>
  admin.auditLogs.filter((a) => {
    if (resultFilter.value !== '全部' && a.result !== resultFilter.value) return false
    const s = q.value.trim().toLowerCase()
    if (!s) return true
    return [a.actor, a.action, a.target, a.traceId, a.detail].join(' ').toLowerCase().includes(s)
  }),
)
const { page, pageSize, pageCount, total, paged, setPage, setPageSize } = usePagination(filtered, 30)
const tableData = computed(() => paged.value)
watch([q, resultFilter], () => setPage(1))

function resultTag(r: AuditLog['result']) {
  if (r === 'success') return 'tag-green'
  if (r === 'denied') return 'tag-red'
  return 'tag-gold'
}
</script>

<template>
  <div class="page">
    <div class="toolbar">
      <div class="chip-row">
        <button v-for="m in (['全部','success','denied','error'] as const)" :key="m" class="chip" :class="{ active: resultFilter===m }" type="button" @click="resultFilter=m">{{ m }}</button>
      </div>
      <div class="search-box"><span class="icon">⌕</span><input class="input" v-model="q" placeholder="搜索 actor / action / trace_id" /></div>
    </div>

    <div class="card table-wrap">
      <vxe-table
        class="mx-vxe"
        :data="tableData"
        border="inner"
        stripe
        height="100%"
        :row-config="{ isHover: true, keyField: 'id' }"
        :scroll-y="{ enabled: true, gt: 20 }"
        show-overflow
        empty-text="无匹配审计记录"
      >
        <vxe-column field="time" title="时间" min-width="150">
          <template #default="{ row }"><span class="mono">{{ row.time }}</span></template>
        </vxe-column>
        <vxe-column field="actor" title="Actor" min-width="100" />
        <vxe-column field="action" title="Action" min-width="120">
          <template #default="{ row }"><span class="mono">{{ row.action }}</span></template>
        </vxe-column>
        <vxe-column field="target" title="Target" min-width="120">
          <template #default="{ row }"><span class="mono">{{ row.target }}</span></template>
        </vxe-column>
        <vxe-column field="result" title="结果" width="100" align="center">
          <template #default="{ row }">
            <span class="tag" :class="resultTag(row.result)">{{ row.result }}</span>
          </template>
        </vxe-column>
        <vxe-column field="traceId" title="trace_id" min-width="140">
          <template #default="{ row }"><span class="mono muted">{{ row.traceId }}</span></template>
        </vxe-column>
        <vxe-column title="操作" width="90" fixed="right">
          <template #default="{ row }">
            <button class="btn btn-ghost btn-sm" type="button" @click="detail = row">详情</button>
          </template>
        </vxe-column>
      </vxe-table>
    </div>

    <PaginationBar
      :page="page"
      :page-size="pageSize"
      :total="total"
      :page-count="pageCount"
      @update:page="setPage"
      @update:page-size="setPageSize"
    />

    <ModalDialog v-if="detail" title="审计详情" @close="detail = null">
      <div class="detail-grid">
        <div><span class="k">时间</span><span>{{ detail.time }}</span></div>
        <div><span class="k">Actor</span><span>{{ detail.actor }}</span></div>
        <div><span class="k">Action</span><span class="mono">{{ detail.action }}</span></div>
        <div><span class="k">Target</span><span class="mono">{{ detail.target }}</span></div>
        <div><span class="k">结果</span><span class="tag" :class="resultTag(detail.result)">{{ detail.result }}</span></div>
        <div><span class="k">trace_id</span><span class="mono">{{ detail.traceId }}</span></div>
        <div class="full"><span class="k">详情</span><p>{{ detail.detail }}</p></div>
      </div>
    </ModalDialog>
  </div>
</template>

<style scoped>
.page { display:flex; flex-direction:column; gap:10px; min-height:100%; height:100%; }
.table-wrap { overflow:hidden; flex:1; min-height:0; display:flex; flex-direction:column; padding:0; }
.table-wrap :deep(.mx-vxe) { flex:1; min-height:240px; }
.detail-grid { display:grid; gap:10px; }
.detail-grid .k { display:block; color:var(--text-3); font-size:12px; margin-bottom:4px; }
.detail-grid p { margin:0; color:var(--text-2); line-height:1.5; }
</style>
