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
      <table class="data-table">
        <thead>
          <tr>
            <th>时间</th><th>Actor</th><th>Action</th><th>Target</th><th>结果</th><th>trace_id</th><th>操作</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="row in paged" :key="row.id">
            <td class="mono">{{ row.time }}</td>
            <td>{{ row.actor }}</td>
            <td class="mono">{{ row.action }}</td>
            <td class="mono">{{ row.target }}</td>
            <td><span class="tag" :class="resultTag(row.result)">{{ row.result }}</span></td>
            <td class="mono muted">{{ row.traceId }}</td>
            <td><button class="btn btn-ghost btn-sm" type="button" @click="detail = row">详情</button></td>
          </tr>
        </tbody>
      </table>
      <div v-if="!filtered.length" class="empty">无匹配审计记录</div>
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
      <template #footer>
        <button class="btn btn-primary" type="button" @click="detail = null">关闭</button>
      </template>
    </ModalDialog>
  </div>
</template>

<style scoped>
.page { display:flex; flex-direction:column; gap:10px; min-height:100%; }
.table-wrap { overflow:auto; flex:1; }
.detail-grid { display:grid; gap:10px; }
.detail-grid .k { display:block; color:var(--text-3); font-size:12px; margin-bottom:4px; }
.detail-grid p { margin:0; color:var(--text-2); line-height:1.5; }
</style>
