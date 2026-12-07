<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useAdminStore } from '@/stores/admin'
import type { DataScope, Role } from '@/shared/types/admin'
import { deleteRole, queryRoles, saveRole } from '@/shared/api/admin'
import ModalDialog from '@/components/common/ModalDialog.vue'
import ConfirmDialog from '@/components/common/ConfirmDialog.vue'
import PaginationBar from '@/components/common/PaginationBar.vue'
import { usePagination } from '@/shared/usePagination'

const admin = useAdminStore()
const qDraft = ref('')
const scopeFilter = ref<'全部' | DataScope>('全部')
const rows = ref<Role[]>([])
const queryError = ref('')
const querying = ref(false)
const showEdit = ref(false)
const showDel = ref(false)
const editing = ref<Role | null>(null)
const form = reactive<Role>({
  id: '', code: '', name: '', dataScope: 'self', description: '', permissionCodes: [], menuIds: [], userIds: [],
})

const scopeOptions: Array<{ value: '全部' | DataScope; label: string }> = [
  { value: '全部', label: '全部' },
  { value: 'all', label: '全部数据' },
  { value: 'dept_and_children', label: '部门及下级' },
  { value: 'dept', label: '本部门' },
  { value: 'self', label: '仅本人' },
  { value: 'custom', label: '自定义' },
]

const { page, pageSize, pageCount, total, paged, setPage, setPageSize } = usePagination(rows, 30)
const tableData = computed(() => paged.value)

function scopeLabel(scope: string) {
  return scopeOptions.find((x) => x.value === scope)?.label || scope
}

async function runQuery() {
  querying.value = true
  queryError.value = ''
  try {
    rows.value = await queryRoles({
      q: qDraft.value,
      dataScope: scopeFilter.value === '全部' ? '' : scopeFilter.value,
    })
    admin.roles = rows.value
    setPage(1)
  } catch {
    rows.value = []
    queryError.value = '角色查询失败，请确认 Studio API 已启动'
  } finally {
    querying.value = false
  }
}

onMounted(async () => {
  if (!admin.menus.length) {
    try {
      await admin.loadRbac()
    } catch {
      /* runQuery surfaces errors */
    }
  }
  await runQuery()
})

watch(scopeFilter, () => {
  void runQuery()
})

function openCreate() {
  editing.value = null
  Object.assign(form, {
    id: '', code: '', name: '', dataScope: 'self', description: '', permissionCodes: [], menuIds: [], userIds: [],
  })
  showEdit.value = true
}
function openEdit(row: Role) {
  editing.value = row
  Object.assign(form, {
    ...row,
    permissionCodes: [...row.permissionCodes],
    menuIds: [...row.menuIds],
    userIds: [...row.userIds],
  })
  showEdit.value = true
}
function toggle(list: string[], id: string) {
  const i = list.indexOf(id)
  if (i >= 0) list.splice(i, 1)
  else list.push(id)
}
async function save() {
  if (!form.code.trim() || !form.name.trim()) return
  queryError.value = ''
  try {
    await saveRole({
      ...form,
      menuIds: [...form.menuIds],
      permissionCodes: [...form.permissionCodes],
      userIds: [...form.userIds],
      builtin: editing.value?.builtin,
    })
    showEdit.value = false
    await runQuery()
    await admin.loadRbac()
  } catch {
    queryError.value = '保存角色失败'
  }
}
function askDel(row: Role) {
  editing.value = row
  showDel.value = true
}
async function confirmDel() {
  if (!editing.value) return
  queryError.value = ''
  try {
    await deleteRole(editing.value.id)
    showDel.value = false
    await runQuery()
    await admin.loadRbac()
  } catch {
    queryError.value = '删除角色失败（内置角色不可删）'
    showDel.value = false
  }
}
</script>

<template>
  <div class="page">
    <div class="toolbar">
      <div class="chip-row">
        <button
          v-for="opt in scopeOptions"
          :key="opt.value"
          class="chip"
          :class="{ active: scopeFilter === opt.value }"
          type="button"
          @click="scopeFilter = opt.value"
        >
          {{ opt.label }}
        </button>
      </div>
      <div class="search-box"><span class="icon">⌕</span><input class="input" v-model="qDraft" placeholder="搜索角色" @keyup.enter="runQuery" /></div>
      <button class="btn btn-ghost btn-sm" type="button" :disabled="querying" @click="runQuery">查询</button>
      <button class="btn btn-primary btn-sm" type="button" @click="openCreate">新建角色</button>
    </div>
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
        empty-text="无匹配角色"
      >
        <vxe-column field="code" title="角色码" min-width="120">
          <template #default="{ row }">
            <span class="mono">{{ row.code }}</span>
            <span v-if="row.builtin" class="tag tag-gray" style="margin-left:6px">内置</span>
          </template>
        </vxe-column>
        <vxe-column field="name" title="名称" min-width="120" />
        <vxe-column field="dataScope" title="数据范围" width="120" align="center">
          <template #default="{ row }">
            <span class="tag tag-blue">{{ scopeLabel(row.dataScope) }}</span>
          </template>
        </vxe-column>
        <vxe-column field="permissionCodes" title="权限数" width="80" align="right">
          <template #default="{ row }">{{ row.permissionCodes.length }}</template>
        </vxe-column>
        <vxe-column field="menuIds" title="菜单数" width="80" align="right">
          <template #default="{ row }">{{ row.menuIds.length }}</template>
        </vxe-column>
        <vxe-column field="userIds" title="用户数" width="80" align="right">
          <template #default="{ row }">{{ row.userIds.length }}</template>
        </vxe-column>
        <vxe-column field="description" title="说明" min-width="140">
          <template #default="{ row }"><span class="muted">{{ row.description }}</span></template>
        </vxe-column>
        <vxe-column title="操作" width="150" fixed="right">
          <template #default="{ row }">
            <button class="btn btn-ghost btn-sm" type="button" @click="openEdit(row)">编辑</button>
            <button class="btn btn-danger btn-sm" type="button" :disabled="!!row.builtin" @click="askDel(row)">删除</button>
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

    <ModalDialog v-if="showEdit" :title="editing ? '编辑角色' : '新建角色'" wide @close="showEdit=false">
      <div class="form-grid">
        <div class="field"><label>角色码</label><input class="input" v-model="form.code" :disabled="!!editing?.builtin" /></div>
        <div class="field"><label>名称</label><input class="input" v-model="form.name" /></div>
        <div class="field"><label>数据范围</label>
          <select class="select" v-model="form.dataScope">
            <option v-for="opt in scopeOptions.filter(x => x.value !== '全部')" :key="opt.value" :value="opt.value">{{ opt.label }}</option>
          </select>
        </div>
        <div class="field full"><label>说明</label><textarea class="textarea" v-model="form.description" /></div>
        <div class="field full"><label>菜单授权</label>
          <div class="checks">
            <label v-for="m in admin.menus" :key="m.id" class="check">
              <input type="checkbox" :checked="form.menuIds.includes(m.id)" @change="toggle(form.menuIds, m.id)" />
              <span>{{ m.title }} <span class="muted mono">{{ m.code }}</span></span>
            </label>
          </div>
        </div>
      </div>
      <template #footer>
        <button class="btn btn-ghost btn-icon" type="button" @click="showEdit=false">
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

    <ConfirmDialog v-if="showDel" message="确认删除该角色？" @cancel="showDel=false" @confirm="confirmDel" />
  </div>
</template>

<style scoped>
.page { display:flex; flex-direction:column; gap:10px; min-height:100%; height:100%; }
.table-wrap { overflow:hidden; flex:1; min-height:0; display:flex; flex-direction:column; padding:0; }
.table-wrap :deep(.mx-vxe) { flex:1; min-height:240px; }
.checks { display:grid; grid-template-columns:1fr 1fr; gap:8px; max-height:160px; overflow:auto; }
.check { display:flex; gap:8px; align-items:flex-start; color:var(--text-2); font-size:12px; }
.error-line { margin:0; color:var(--danger, #c44); font-size:12px; }
</style>
