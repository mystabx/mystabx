<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import { useAdminStore } from '@/stores/admin'
import type { SysUser } from '@/shared/types/admin'
import ModalDialog from '@/components/common/ModalDialog.vue'
import ConfirmDialog from '@/components/common/ConfirmDialog.vue'

const admin = useAdminStore()
const q = ref('')
const modeFilter = ref<'全部' | 'solo' | 'institution'>('全部')
const showEdit = ref(false)
const showDel = ref(false)
const editing = ref<SysUser | null>(null)
const form = reactive<SysUser>({
  id: '', username: '', displayName: '', email: '', status: 'active', roleIds: [], mode: 'institution',
})

const rows = computed(() =>
  admin.users.filter((u) => {
    if (modeFilter.value !== '全部' && u.mode !== modeFilter.value) return false
    const s = q.value.trim().toLowerCase()
    if (!s) return true
    return [u.username, u.displayName, u.email].join(' ').toLowerCase().includes(s)
  }),
)

function roleNames(ids: string[]) {
  return ids.map((id) => admin.roles.find((r) => r.id === id)?.name || id).join('、')
}
function openCreate() {
  editing.value = null
  Object.assign(form, { id: '', username: '', displayName: '', email: '', status: 'active', roleIds: [], mode: 'institution' })
  showEdit.value = true
}
function openEdit(row: SysUser) {
  editing.value = row
  Object.assign(form, { ...row, roleIds: [...row.roleIds] })
  showEdit.value = true
}
function toggleRole(id: string) {
  const i = form.roleIds.indexOf(id)
  if (i >= 0) form.roleIds.splice(i, 1)
  else form.roleIds.push(id)
}
function save() {
  if (!form.username.trim() || !form.displayName.trim()) return
  admin.upsertUser({ ...form, id: form.id || `u_${Date.now().toString(36)}`, roleIds: [...form.roleIds] })
  showEdit.value = false
}
function askDel(row: SysUser) {
  editing.value = row
  showDel.value = true
}
function confirmDel() {
  if (editing.value) admin.removeUser(editing.value.id)
  showDel.value = false
}
</script>

<template>
  <div class="page">
    <div class="toolbar">
      <div class="chip-row">
        <button v-for="m in (['全部','solo','institution'] as const)" :key="m" class="chip" :class="{ active: modeFilter===m }" type="button" @click="modeFilter=m">{{ m }}</button>
      </div>
      <div class="search-box"><span class="icon">⌕</span><input class="input" v-model="q" placeholder="搜索用户名 / 显示名" /></div>
      <button class="btn btn-primary btn-sm" type="button" @click="openCreate">新建用户</button>
    </div>

    <div class="card table-wrap">
      <table class="data-table">
        <thead>
          <tr><th>用户名</th><th>显示名</th><th>模式</th><th>角色</th><th>状态</th><th>最近登录</th><th>操作</th></tr>
        </thead>
        <tbody>
          <tr v-for="row in rows" :key="row.id">
            <td class="mono">{{ row.username }}</td>
            <td>{{ row.displayName }}</td>
            <td><span class="tag" :class="row.mode==='solo'?'tag-accent':'tag-blue'">{{ row.mode }}</span></td>
            <td>{{ roleNames(row.roleIds) }}</td>
            <td><span class="tag" :class="row.status==='active'?'tag-green':'tag-gray'">{{ row.status==='active'?'启用':'停用' }}</span></td>
            <td class="muted mono">{{ row.lastLoginAt || '—' }}</td>
            <td>
              <button class="btn btn-ghost btn-sm" type="button" @click="openEdit(row)">编辑</button>
              <button class="btn btn-danger btn-sm" type="button" :disabled="row.id==='u1'" @click="askDel(row)">删除</button>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <ModalDialog v-if="showEdit" :title="editing ? '编辑用户' : '新建用户'" wide @close="showEdit=false">
      <div class="form-grid">
        <div class="field"><label>用户名</label><input class="input" v-model="form.username" /></div>
        <div class="field"><label>显示名</label><input class="input" v-model="form.displayName" /></div>
        <div class="field"><label>邮箱</label><input class="input" v-model="form.email" /></div>
        <div class="field"><label>模式</label>
          <select class="select" v-model="form.mode"><option value="solo">solo</option><option value="institution">institution</option></select>
        </div>
        <div class="field"><label>状态</label>
          <select class="select" v-model="form.status"><option value="active">启用</option><option value="disabled">停用</option></select>
        </div>
        <div class="field full"><label>绑定角色</label>
          <div class="checks">
            <label v-for="r in admin.roles" :key="r.id" class="check">
              <input type="checkbox" :checked="form.roleIds.includes(r.id)" @change="toggleRole(r.id)" />
              <span>{{ r.name }} <span class="muted">({{ r.scope }})</span></span>
            </label>
          </div>
        </div>
      </div>
      <template #footer>
        <button class="btn btn-ghost" type="button" @click="showEdit=false">取消</button>
        <button class="btn btn-primary" type="button" @click="save">保存</button>
      </template>
    </ModalDialog>

    <ConfirmDialog v-if="showDel" message="确认删除该用户？" @cancel="showDel=false" @confirm="confirmDel" />
  </div>
</template>

<style scoped>
.page { display:flex; flex-direction:column; gap:10px; }
.table-wrap { overflow:auto; }
.checks { display:grid; grid-template-columns:1fr 1fr; gap:8px; }
.check { display:flex; gap:8px; align-items:center; color:var(--text-2); }
</style>
