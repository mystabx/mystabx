<script setup lang="ts">
import { computed, reactive, ref, watch } from 'vue'
import { useAdminStore } from '@/stores/admin'
import type { SysUser } from '@/shared/types/admin'
import ModalDialog from '@/components/common/ModalDialog.vue'
import ConfirmDialog from '@/components/common/ConfirmDialog.vue'
import PaginationBar from '@/components/common/PaginationBar.vue'
import { usePagination } from '@/shared/usePagination'

const admin = useAdminStore()
const q = ref('')
const modeFilter = ref<'全部' | 'solo' | 'institution'>('全部')
const showEdit = ref(false)
const showDel = ref(false)
const editing = ref<SysUser | null>(null)
const form = reactive<SysUser>({
  id: '', username: '', displayName: '', email: '', status: 'active', roleIds: [], mode: 'institution',
})

const filtered = computed(() =>
  admin.users.filter((u) => {
    if (modeFilter.value !== '全部' && u.mode !== modeFilter.value) return false
    const s = q.value.trim().toLowerCase()
    if (!s) return true
    return [u.username, u.displayName, u.email].join(' ').toLowerCase().includes(s)
  }),
)
const { page, pageSize, pageCount, total, paged, setPage, setPageSize } = usePagination(filtered, 30)
watch([q, modeFilter], () => setPage(1))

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
    <div class="page-body">
      <div class="toolbar">
        <div class="chip-row">
          <button
            v-for="m in (['全部','solo','institution'] as const)"
            :key="m"
            class="chip"
            :class="{ active: modeFilter===m }"
            type="button"
            @click="modeFilter=m"
          >{{ m }}</button>
        </div>
        <div class="search-box"><span class="icon">⌕</span><input class="input" v-model="q" placeholder="搜索用户名 / 显示名" /></div>
        <button class="btn btn-primary btn-sm" type="button" @click="openCreate">新建用户</button>
      </div>

      <div class="card table-wrap">
        <table class="data-table users-table">
          <thead>
            <tr>
              <th>用户名</th>
              <th>显示名</th>
              <th>模式</th>
              <th>角色</th>
              <th>状态</th>
              <th>最近登录</th>
              <th class="ops">操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="row in paged" :key="row.id">
              <td class="mono">{{ row.username }}</td>
              <td>{{ row.displayName }}</td>
              <td><span class="tag" :class="row.mode==='solo'?'tag-accent':'tag-blue'">{{ row.mode }}</span></td>
              <td>{{ roleNames(row.roleIds) }}</td>
              <td><span class="tag" :class="row.status==='active'?'tag-green':'tag-gray'">{{ row.status==='active'?'启用':'停用' }}</span></td>
              <td class="muted mono">{{ row.lastLoginAt || '—' }}</td>
              <td class="ops">
                <button class="text-btn" type="button" @click="openEdit(row)">
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
                    <path d="M12 20h9" stroke-linecap="round" />
                    <path d="M16.5 3.5a2.1 2.1 0 0 1 3 3l1 1a2.1 2.1 0 0 1 0 3L10 18l-4 1 1-4 9.5-11.5Z" stroke-linejoin="round" />
                  </svg>
                  编辑
                </button>
                <button class="text-btn danger" type="button" :disabled="row.id==='u1'" @click="askDel(row)">
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
                    <path d="M3 6h18" stroke-linecap="round" />
                    <path d="M8 6V4h8v2" stroke-linecap="round" />
                    <path d="M6 6l1 14h10l1-14" stroke-linejoin="round" />
                    <path d="M10 11v6M14 11v6" stroke-linecap="round" />
                  </svg>
                  删除
                </button>
              </td>
            </tr>
          </tbody>
        </table>
        <div v-if="!filtered.length" class="empty">无匹配用户</div>
      </div>
    </div>

    <div class="page-footer">
      <PaginationBar
        :page="page"
        :page-size="pageSize"
        :total="total"
        :page-count="pageCount"
        :page-sizes="[10, 30, 50, 100]"
        @update:page="setPage"
        @update:page-size="setPageSize"
      />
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
.page {
  display: flex;
  flex-direction: column;
  min-height: 100%;
  height: 100%;
}
.page-body {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  gap: 10px;
}
.page-footer {
  flex-shrink: 0;
  margin-top: auto;
  padding-top: 8px;
  border-top: 1px solid var(--border);
  background: var(--bg-1);
  position: sticky;
  bottom: 0;
  z-index: 5;
}
.table-wrap {
  overflow: auto;
  flex: 1;
  min-height: 0;
}
.users-table th,
.users-table td {
  padding: 10px 12px;
}
.users-table tbody tr:nth-child(even) td {
  background: color-mix(in srgb, var(--bg-3) 55%, transparent);
}
.users-table tbody tr:hover td {
  background: var(--bg-hover);
}
.ops {
  width: 160px;
  white-space: nowrap;
}
.text-btn {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  height: 28px;
  padding: 0 6px;
  margin-right: 4px;
  border: none;
  border-radius: 4px;
  background: transparent;
  color: var(--accent-strong);
  font-size: 12px;
  cursor: pointer;
}
.text-btn svg {
  width: 14px;
  height: 14px;
}
.text-btn:hover {
  background: var(--accent-soft);
}
.text-btn.danger {
  color: var(--danger);
}
.text-btn.danger:hover {
  background: color-mix(in srgb, var(--danger) 12%, transparent);
}
.text-btn:disabled {
  opacity: 0.4;
  cursor: not-allowed;
}
.checks { display:grid; grid-template-columns:1fr 1fr; gap:8px; }
.check { display:flex; gap:8px; align-items:center; color:var(--text-2); }
</style>
