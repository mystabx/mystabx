<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { useAdminStore } from '@/stores/admin'
import type { SysUser } from '@/shared/types/admin'
import { deleteUser, queryUsers, saveUser } from '@/shared/api/admin'
import ModalDialog from '@/components/common/ModalDialog.vue'
import ConfirmDialog from '@/components/common/ConfirmDialog.vue'
import PaginationBar from '@/components/common/PaginationBar.vue'
import { usePagination } from '@/shared/usePagination'

const admin = useAdminStore()
const qDraft = ref('')
const modeFilter = ref<'全部' | 'solo' | 'institution'>('全部')
const rows = ref<SysUser[]>([])
const queryError = ref('')
const querying = ref(false)
const showEdit = ref(false)
const showDel = ref(false)
const editing = ref<SysUser | null>(null)
const form = reactive<SysUser>({
  id: '', username: '', displayName: '', email: '', status: 'active', roleIds: [], mode: 'institution',
})

const modeOptions = [
  { value: '全部' as const, label: '全部' },
  { value: 'solo' as const, label: '个人', en: 'solo' },
  { value: 'institution' as const, label: '机构', en: 'institution' },
]

const { page, pageSize, pageCount, total, paged, setPage, setPageSize } = usePagination(rows, 30)

function modeLabel(mode: string) {
  if (mode === 'solo') return '个人'
  if (mode === 'institution') return '机构'
  return mode
}

async function runQuery() {
  querying.value = true
  queryError.value = ''
  try {
    rows.value = await queryUsers({
      q: qDraft.value,
      mode: modeFilter.value === '全部' ? '' : modeFilter.value,
    })
    setPage(1)
  } catch {
    rows.value = []
    queryError.value = '用户查询失败，请确认 Studio API 已启动'
  } finally {
    querying.value = false
  }
}

onMounted(() => {
  void runQuery()
})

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
async function save() {
  if (!form.username.trim() || !form.displayName.trim()) return
  queryError.value = ''
  try {
    await saveUser({ ...form, roleIds: [...form.roleIds] })
    showEdit.value = false
    await runQuery()
  } catch {
    queryError.value = '保存用户失败'
  }
}
function askDel(row: SysUser) {
  editing.value = row
  showDel.value = true
}
async function confirmDel() {
  if (!editing.value) return
  queryError.value = ''
  try {
    await deleteUser(editing.value.id)
    showDel.value = false
    await runQuery()
  } catch {
    queryError.value = '删除用户失败'
    showDel.value = false
  }
}
</script>

<template>
  <div class="page">
    <div class="page-body">
      <div class="toolbar">
        <form class="user-query" @submit.prevent="runQuery">
          <div class="mode-scopes" role="group" aria-label="模式筛选">
            <button
              v-for="m in modeOptions"
              :key="m.value"
              class="scope-btn"
              :class="{ active: modeFilter === m.value }"
              type="button"
              @click="modeFilter = m.value"
            >
              <span>{{ m.label }}</span>
              <small v-if="m.en">{{ m.en }}</small>
            </button>
          </div>
          <div class="search-box">
            <svg class="search-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
              <circle cx="11" cy="11" r="7" />
              <path d="m20 20-3.5-3.5" stroke-linecap="round" />
            </svg>
            <input class="input" v-model="qDraft" placeholder="搜索用户名 / 显示名" />
          </div>
          <button class="btn btn-primary btn-sm" type="submit" :disabled="querying">查询</button>
        </form>
        <button class="btn btn-primary btn-sm" type="button" @click="openCreate">新建用户</button>
      </div>
      <p v-if="queryError" class="query-error">{{ queryError }}</p>

      <div class="card table-wrap">
        <table class="data-table users-table">
          <thead>
            <tr>
              <th>用户名</th>
              <th>显示名</th>
              <th class="col-mode">模式</th>
              <th>角色</th>
              <th class="col-status">状态</th>
              <th>最近登录</th>
              <th class="ops">操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="row in paged" :key="row.id">
              <td class="mono">{{ row.username }}</td>
              <td>{{ row.displayName }}</td>
              <td class="col-mode">
                <span class="tag mode-tag" :class="row.mode === 'solo' ? 'tag-accent' : 'tag-blue'">
                  <span>{{ modeLabel(row.mode) }}</span>
                  <small>{{ row.mode }}</small>
                </span>
              </td>
              <td>{{ roleNames(row.roleIds) }}</td>
              <td class="col-status"><span class="tag" :class="row.status==='active'?'tag-green':'tag-gray'">{{ row.status==='active'?'启用':'停用' }}</span></td>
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
        <div v-if="!rows.length" class="empty">无匹配用户</div>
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
          <select class="select" v-model="form.mode">
            <option value="solo">个人（solo）</option>
            <option value="institution">机构（institution）</option>
          </select>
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
.user-query {
  display: flex;
  align-items: center;
  gap: 10px;
  flex-wrap: wrap;
  flex: 1;
}
.mode-scopes {
  display: inline-flex;
  padding: 3px;
  border: 1px solid var(--border);
  border-radius: 8px;
  background: var(--bg-2);
}
.scope-btn {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  height: 24px;
  padding: 0 10px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: var(--text-3);
  font-size: 12px;
  cursor: pointer;
}
.scope-btn small {
  font-size: 10px;
  opacity: 0.72;
  font-weight: 400;
}
.scope-btn.active {
  background: var(--chip-active-bg);
  color: var(--chip-active-fg);
  font-weight: 600;
}
.search-box {
  position: relative;
  min-width: 220px;
}
.search-box .input {
  height: 30px;
  padding-left: 30px;
  border-radius: 8px;
}
.search-icon {
  position: absolute;
  left: 9px;
  top: 50%;
  transform: translateY(-50%);
  width: 14px;
  height: 14px;
  color: var(--text-4);
  pointer-events: none;
}
.query-error {
  margin: 0;
  color: var(--danger);
  font-size: 12px;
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
.users-table th {
  height: 34px;
  padding: 0 10px;
  background: linear-gradient(180deg, #f8fafd 0%, #f3f6fb 100%);
  color: #6b7280;
  font-size: 12px;
  font-weight: 600;
  letter-spacing: 0.02em;
  border-bottom: 1px solid var(--border);
}
.users-table td {
  height: 36px;
  padding: 0 10px;
  border-bottom: 1px solid color-mix(in srgb, var(--border) 70%, transparent);
}
.users-table tbody tr:nth-child(even) td {
  background: color-mix(in srgb, var(--bg-3) 45%, transparent);
}
.users-table tbody tr:hover td {
  background: var(--bg-hover);
}
.col-mode,
.col-status {
  text-align: center;
}
.mode-tag {
  gap: 4px;
  height: 22px;
  padding: 0 8px;
}
.mode-tag small {
  font-size: 10px;
  opacity: 0.72;
  font-weight: 400;
  text-transform: none;
}
.ops {
  width: 160px;
  white-space: nowrap;
}
.text-btn {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  height: 26px;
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

[data-theme='dark'] .users-table th {
  background: linear-gradient(180deg, #101a2b 0%, #0d1626 100%);
  color: #8d99ab;
}
</style>
