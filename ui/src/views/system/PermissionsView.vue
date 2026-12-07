<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useAdminStore } from '@/stores/admin'
import type { Permission } from '@/shared/types/admin'
import { queryPermissions, savePermission } from '@/shared/api/admin'
import ModalDialog from '@/components/common/ModalDialog.vue'
import PaginationBar from '@/components/common/PaginationBar.vue'
import { usePagination } from '@/shared/usePagination'

const admin = useAdminStore()
const qDraft = ref('')
const moduleFilter = ref('全部')
const rows = ref<Permission[]>([])
const queryError = ref('')
const querying = ref(false)
const showEdit = ref(false)
const editing = ref<Permission | null>(null)
const form = reactive<Permission>({
  id: '', code: '', name: '', module: '', menuId: '', menuCode: '', menuPath: '', enabled: true, description: '',
})

const modules = computed(() => ['全部', ...Array.from(new Set(rows.value.map((p) => p.module)))])
const { page, pageSize, pageCount, total, paged, setPage, setPageSize } = usePagination(rows, 30)
const tableData = computed(() => paged.value)

async function runQuery() {
  querying.value = true
  queryError.value = ''
  try {
    rows.value = await queryPermissions({
      q: qDraft.value,
      module: moduleFilter.value === '全部' ? '' : moduleFilter.value,
    })
    admin.permissions = rows.value
    setPage(1)
  } catch {
    rows.value = []
    queryError.value = '权限查询失败，请确认 Studio API 已启动'
  } finally {
    querying.value = false
  }
}

onMounted(() => {
  void runQuery()
})
watch(moduleFilter, () => {
  void runQuery()
})

function openEdit(row: Permission) {
  editing.value = row
  Object.assign(form, { ...row })
  showEdit.value = true
}
async function save() {
  if (!form.code.trim() || !form.name.trim()) return
  queryError.value = ''
  try {
    await savePermission({ ...form })
    showEdit.value = false
    await runQuery()
    await admin.loadRbac()
  } catch {
    queryError.value = '保存权限失败（权限码挂在菜单上）'
  }
}
</script>

<template>
  <div class="page">
    <div class="toolbar">
      <div class="chip-row">
        <button v-for="m in modules" :key="m" class="chip" :class="{ active: moduleFilter === m }" type="button" @click="moduleFilter = m">{{ m }}</button>
      </div>
      <div class="search-box">
        <span class="icon">⌕</span>
        <input class="input" v-model="qDraft" placeholder="搜索权限码 / 名称" @keyup.enter="runQuery" />
      </div>
      <button class="btn btn-ghost btn-sm" type="button" :disabled="querying" @click="runQuery">查询</button>
    </div>
    <p class="hint">权限码派生自 `sys_menus.permission`，不单独建表；新建请在菜单管理挂权限码。</p>
    <p v-if="queryError" class="error-line">{{ queryError }}</p>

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
        empty-text="无匹配权限"
      >
        <vxe-column field="code" title="权限码" min-width="160">
          <template #default="{ row }"><span class="mono">{{ row.code }}</span></template>
        </vxe-column>
        <vxe-column field="name" title="名称" min-width="120" />
        <vxe-column field="module" title="模块" width="120" />
        <vxe-column field="menuPath" title="菜单路径" min-width="140">
          <template #default="{ row }"><span class="mono muted">{{ row.menuPath || '—' }}</span></template>
        </vxe-column>
        <vxe-column field="enabled" title="状态" width="90" align="center">
          <template #default="{ row }">
            <span class="tag" :class="row.enabled ? 'tag-green' : 'tag-gray'">{{ row.enabled ? '启用' : '停用' }}</span>
          </template>
        </vxe-column>
        <vxe-column field="description" title="说明" min-width="140">
          <template #default="{ row }"><span class="muted">{{ row.description }}</span></template>
        </vxe-column>
        <vxe-column title="操作" width="100" fixed="right">
          <template #default="{ row }">
            <button class="btn btn-ghost btn-sm" type="button" @click="openEdit(row)">编辑</button>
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

    <ModalDialog v-if="showEdit" title="编辑权限码" @close="showEdit = false">
      <div class="form-grid">
        <div class="field"><label>权限码</label><input class="input" v-model="form.code" placeholder="module:action" /></div>
        <div class="field"><label>名称</label><input class="input" v-model="form.name" /></div>
        <div class="field"><label>菜单</label><input class="input" :value="form.menuCode" disabled /></div>
        <div class="field"><label>启用</label>
          <select class="select" v-model="form.enabled">
            <option :value="true">是</option><option :value="false">否</option>
          </select>
        </div>
      </div>
      <template #footer>
        <button class="btn btn-ghost btn-icon" type="button" @click="showEdit = false">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
            <path d="M6 6l12 12M18 6 6 18" stroke-linecap="round" />
          </svg>
          取消
        </button>
        <button class="btn btn-primary btn-icon" type="button" @click="save">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
            <path d="M5 12l5 5L20 7" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
          保存
        </button>
      </template>
    </ModalDialog>
  </div>
</template>

<style scoped>
.page { display: flex; flex-direction: column; gap: 10px; min-height: 100%; height: 100%; }
.table-wrap { overflow:hidden; flex:1; min-height:0; display:flex; flex-direction:column; padding:0; }
.table-wrap :deep(.mx-vxe) { flex:1; min-height:240px; }
.hint { margin:0; color:var(--text-3, #888); font-size:12px; }
.error-line { margin:0; color:var(--danger, #c44); font-size:12px; }
</style>
