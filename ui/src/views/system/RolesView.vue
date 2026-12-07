<script setup lang="ts">
import { computed, reactive, ref, watch } from 'vue'
import { useAdminStore } from '@/stores/admin'
import type { Role } from '@/shared/types/admin'
import ModalDialog from '@/components/common/ModalDialog.vue'
import ConfirmDialog from '@/components/common/ConfirmDialog.vue'
import PaginationBar from '@/components/common/PaginationBar.vue'
import { usePagination } from '@/shared/usePagination'

const admin = useAdminStore()
const q = ref('')
const scopeFilter = ref<'全部' | 'solo' | 'institution'>('全部')
const showEdit = ref(false)
const showDel = ref(false)
const editing = ref<Role | null>(null)
const form = reactive<Role>({
  id: '', code: '', name: '', scope: 'institution', description: '', permissionIds: [], menuIds: [], userIds: [],
})

const filtered = computed(() =>
  admin.roles.filter((r) => {
    if (scopeFilter.value !== '全部' && r.scope !== scopeFilter.value) return false
    const s = q.value.trim().toLowerCase()
    if (!s) return true
    return [r.code, r.name, r.description].join(' ').toLowerCase().includes(s)
  }),
)
const { page, pageSize, pageCount, total, paged, setPage, setPageSize } = usePagination(filtered, 30)
const tableData = computed(() => paged.value)
watch([q, scopeFilter], () => setPage(1))

function scopeLabel(scope: string) {
  if (scope === 'solo') return '个人'
  if (scope === 'institution') return '机构'
  return scope
}

function openCreate() {
  editing.value = null
  Object.assign(form, { id: '', code: '', name: '', scope: 'institution', description: '', permissionIds: [], menuIds: [], userIds: [] })
  showEdit.value = true
}
function openEdit(row: Role) {
  editing.value = row
  Object.assign(form, { ...row, permissionIds: [...row.permissionIds], menuIds: [...row.menuIds], userIds: [...row.userIds] })
  showEdit.value = true
}
function toggle(list: string[], id: string) {
  const i = list.indexOf(id)
  if (i >= 0) list.splice(i, 1)
  else list.push(id)
}
function save() {
  if (!form.code.trim() || !form.name.trim()) return
  admin.upsertRole({
    ...form,
    id: form.id || `r_${Date.now().toString(36)}`,
    permissionIds: [...form.permissionIds],
    menuIds: [...form.menuIds],
    userIds: [...form.userIds],
    builtin: editing.value?.builtin,
  })
  showEdit.value = false
}
function askDel(row: Role) {
  editing.value = row
  showDel.value = true
}
function confirmDel() {
  if (editing.value) admin.removeRole(editing.value.id)
  showDel.value = false
}
</script>

<template>
  <div class="page">
    <div class="toolbar">
      <div class="chip-row">
        <button class="chip" :class="{ active: scopeFilter==='全部' }" type="button" @click="scopeFilter='全部'">全部</button>
        <button class="chip" :class="{ active: scopeFilter==='solo' }" type="button" @click="scopeFilter='solo'">个人</button>
        <button class="chip" :class="{ active: scopeFilter==='institution' }" type="button" @click="scopeFilter='institution'">机构</button>
      </div>
      <div class="search-box"><span class="icon">⌕</span><input class="input" v-model="q" placeholder="搜索角色" /></div>
      <button class="btn btn-primary btn-sm" type="button" @click="openCreate">新建角色</button>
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
        empty-text="无匹配角色"
      >
        <vxe-column field="code" title="角色码" min-width="120">
          <template #default="{ row }">
            <span class="mono">{{ row.code }}</span>
            <span v-if="row.builtin" class="tag tag-gray" style="margin-left:6px">内置</span>
          </template>
        </vxe-column>
        <vxe-column field="name" title="名称" min-width="120" />
        <vxe-column field="scope" title="范围" width="100" align="center">
          <template #default="{ row }">
            <span class="tag" :class="row.scope==='solo'?'tag-accent':'tag-blue'">{{ scopeLabel(row.scope) }}</span>
          </template>
        </vxe-column>
        <vxe-column field="permissionIds" title="权限数" width="80" align="right">
          <template #default="{ row }">{{ row.permissionIds.length }}</template>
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
        <div class="field"><label>角色码</label><input class="input" v-model="form.code" /></div>
        <div class="field"><label>名称</label><input class="input" v-model="form.name" /></div>
        <div class="field"><label>范围</label>
          <select class="select" v-model="form.scope">
            <option value="solo">个人（solo）</option>
            <option value="institution">机构（institution）</option>
          </select>
        </div>
        <div class="field full"><label>说明</label><textarea class="textarea" v-model="form.description" /></div>
        <div class="field full"><label>权限</label>
          <div class="checks">
            <label v-for="p in admin.permissions" :key="p.id" class="check">
              <input type="checkbox" :checked="form.permissionIds.includes(p.id)" @change="toggle(form.permissionIds, p.id)" />
              <span>{{ p.name }} <span class="muted mono">{{ p.code }}</span></span>
            </label>
          </div>
        </div>
        <div class="field full"><label>菜单</label>
          <div class="checks">
            <label v-for="m in admin.menus" :key="m.id" class="check">
              <input type="checkbox" :checked="form.menuIds.includes(m.id)" @change="toggle(form.menuIds, m.id)" />
              <span>{{ m.title }} <span class="muted">{{ m.path }}</span></span>
            </label>
          </div>
        </div>
        <div class="field full"><label>用户</label>
          <div class="checks">
            <label v-for="u in admin.users" :key="u.id" class="check">
              <input type="checkbox" :checked="form.userIds.includes(u.id)" @change="toggle(form.userIds, u.id)" />
              <span>{{ u.displayName }} <span class="muted">{{ u.username }}</span></span>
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
</style>
