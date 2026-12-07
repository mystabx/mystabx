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
watch([q, scopeFilter], () => setPage(1))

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
        <button v-for="m in (['全部','solo','institution'] as const)" :key="m" class="chip" :class="{ active: scopeFilter===m }" type="button" @click="scopeFilter=m">{{ m }}</button>
      </div>
      <div class="search-box"><span class="icon">⌕</span><input class="input" v-model="q" placeholder="搜索角色" /></div>
      <button class="btn btn-primary btn-sm" type="button" @click="openCreate">新建角色</button>
    </div>

    <div class="card table-wrap">
      <table class="data-table">
        <thead>
          <tr><th>角色码</th><th>名称</th><th>范围</th><th class="num">权限数</th><th class="num">菜单数</th><th class="num">用户数</th><th>说明</th><th>操作</th></tr>
        </thead>
        <tbody>
          <tr v-for="row in paged" :key="row.id">
            <td class="mono">{{ row.code }} <span v-if="row.builtin" class="tag tag-gray">内置</span></td>
            <td>{{ row.name }}</td>
            <td><span class="tag" :class="row.scope==='solo'?'tag-accent':'tag-blue'">{{ row.scope }}</span></td>
            <td class="num">{{ row.permissionIds.length }}</td>
            <td class="num">{{ row.menuIds.length }}</td>
            <td class="num">{{ row.userIds.length }}</td>
            <td class="muted">{{ row.description }}</td>
            <td>
              <button class="btn btn-ghost btn-sm" type="button" @click="openEdit(row)">编辑</button>
              <button class="btn btn-danger btn-sm" type="button" :disabled="!!row.builtin" @click="askDel(row)">删除</button>
            </td>
          </tr>
        </tbody>
      </table>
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
          <select class="select" v-model="form.scope"><option value="solo">solo</option><option value="institution">institution</option></select>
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
        <button class="btn btn-ghost" type="button" @click="showEdit=false">取消</button>
        <button class="btn btn-primary" type="button" @click="save">保存</button>
      </template>
    </ModalDialog>

    <ConfirmDialog v-if="showDel" message="确认删除该角色？" @cancel="showDel=false" @confirm="confirmDel" />
  </div>
</template>

<style scoped>
.page { display:flex; flex-direction:column; gap:10px; min-height:100%; }
.table-wrap { overflow:auto; flex:1; }
.checks { display:grid; grid-template-columns:1fr 1fr; gap:8px; max-height:160px; overflow:auto; }
.check { display:flex; gap:8px; align-items:flex-start; color:var(--text-2); font-size:12px; }
</style>
