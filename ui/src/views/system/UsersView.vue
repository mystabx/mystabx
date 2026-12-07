<script setup lang="ts">
import { computed, onMounted, onUnmounted, reactive, ref } from 'vue'
import { useAdminStore } from '@/stores/admin'
import type { SysUser } from '@/shared/types/admin'
import { deleteUser, queryUsers, saveUser } from '@/shared/api/admin'
import { USER_MODE_DICT, userModeLabel, userModeTagClass } from '@/shared/dict/userMode'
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
const roleOpen = ref(false)
const form = reactive<SysUser>({
  id: '', username: '', displayName: '', email: '', status: 'active', roleIds: [], mode: 'institution',
})

const modeOptions = [
  { value: '全部' as const, label: '全部' },
  ...USER_MODE_DICT.map((d) => ({ value: d.value, label: d.label })),
]

const dataScopeLabel: Record<string, string> = {
  all: '全部数据',
  dept_and_children: '部门及下级',
  dept: '本部门',
  self: '仅本人',
  custom: '自定义',
}

const { page, pageSize, pageCount, total, paged, setPage, setPageSize } = usePagination(rows, 30)
const tableData = computed(() => paged.value)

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
  document.addEventListener('click', onDocClick)
  void admin.loadRbac()
  void runQuery()
})
onUnmounted(() => document.removeEventListener('click', onDocClick))

function onDocClick(e: MouseEvent) {
  const target = e.target as HTMLElement | null
  if (!target?.closest('.role-dd')) roleOpen.value = false
}

function roleNames(ids: string[]) {
  return ids.map((id) => admin.roles.find((r) => r.id === id)?.name || id).join('、')
}
function roleSummary() {
  if (!form.roleIds.length) return '选择角色'
  return roleNames(form.roleIds)
}
function openCreate() {
  editing.value = null
  Object.assign(form, { id: '', username: '', displayName: '', email: '', status: 'active', roleIds: [], mode: 'institution' })
  roleOpen.value = false
  showEdit.value = true
}
function openEdit(row: SysUser) {
  editing.value = row
  Object.assign(form, { ...row, roleIds: [...row.roleIds] })
  roleOpen.value = false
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
              {{ m.label }}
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
        <vxe-table
          class="mx-vxe users-vxe"
          :data="tableData"
          border="inner"
          stripe
          height="100%"
          :row-config="{ isHover: true, keyField: 'id' }"
          :column-config="{ resizable: true }"
          :scroll-y="{ enabled: true, gt: 20 }"
          show-overflow
          empty-text="无匹配用户"
        >
          <vxe-column field="username" title="用户名" min-width="100">
            <template #default="{ row }"><span class="mono cell-strong">{{ row.username }}</span></template>
          </vxe-column>
          <vxe-column field="displayName" title="显示名" min-width="110" />
          <vxe-column field="mode" title="模式" width="72" align="center">
            <template #default="{ row }">
              <span class="tag" :class="userModeTagClass(row.mode)">{{ userModeLabel(row.mode) }}</span>
            </template>
          </vxe-column>
          <vxe-column field="roleIds" title="角色" min-width="120">
            <template #default="{ row }"><span class="cell-roles">{{ roleNames(row.roleIds) }}</span></template>
          </vxe-column>
          <vxe-column field="status" title="状态" width="72" align="center">
            <template #default="{ row }">
              <span class="tag" :class="row.status === 'active' ? 'tag-green' : 'tag-gray'">
                {{ row.status === 'active' ? '启用' : '停用' }}
              </span>
            </template>
          </vxe-column>
          <vxe-column field="lastLoginAt" title="最近登录" min-width="138">
            <template #default="{ row }"><span class="muted mono cell-time">{{ row.lastLoginAt || '—' }}</span></template>
          </vxe-column>
          <vxe-column title="操作" width="118" fixed="right" align="center">
            <template #default="{ row }">
              <div class="ops">
                <button class="text-btn" type="button" @click="openEdit(row)">
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
                    <path d="M12 20h9" stroke-linecap="round" />
                    <path d="M16.5 3.5a2.1 2.1 0 0 1 3 3l1 1a2.1 2.1 0 0 1 0 3L10 18l-4 1 1-4 9.5-11.5Z" stroke-linejoin="round" />
                  </svg>
                  编辑
                </button>
                <button class="text-btn danger" type="button" :disabled="row.id === 'u1'" @click="askDel(row)">
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
                    <path d="M3 6h18" stroke-linecap="round" />
                    <path d="M8 6V4h8v2" stroke-linecap="round" />
                    <path d="M6 6l1 14h10l1-14" stroke-linejoin="round" />
                    <path d="M10 11v6M14 11v6" stroke-linecap="round" />
                  </svg>
                  删除
                </button>
              </div>
            </template>
          </vxe-column>
        </vxe-table>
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

    <ModalDialog v-if="showEdit" :title="editing ? '编辑用户' : '新建用户'" wide @close="showEdit=false; roleOpen=false">
      <div class="form-grid">
        <div class="field"><label>用户名</label><input class="input" v-model="form.username" /></div>
        <div class="field"><label>显示名</label><input class="input" v-model="form.displayName" /></div>
        <div class="field"><label>邮箱</label><input class="input" v-model="form.email" /></div>
        <div class="field"><label>模式</label>
          <select class="select" v-model="form.mode">
            <option v-for="d in USER_MODE_DICT" :key="d.value" :value="d.value">{{ d.label }}</option>
          </select>
        </div>
        <div class="field"><label>状态</label>
          <select class="select" v-model="form.status"><option value="active">启用</option><option value="disabled">停用</option></select>
        </div>
        <div class="field full"><label>绑定角色</label>
          <div class="role-dd" @click.stop>
            <button class="select role-dd-trigger" type="button" @click="roleOpen = !roleOpen">
              <span class="role-dd-label" :class="{ placeholder: !form.roleIds.length }">{{ roleSummary() }}</span>
            </button>
            <div v-if="roleOpen" class="role-dd-panel" role="listbox" aria-multiselectable="true">
              <label
                v-for="r in admin.roles"
                :key="r.id"
                class="role-dd-item"
                :class="{ on: form.roleIds.includes(r.id) }"
              >
                <input type="checkbox" :checked="form.roleIds.includes(r.id)" @change="toggleRole(r.id)" />
                <span>{{ r.name }} <span class="muted">({{ dataScopeLabel[r.dataScope] || r.dataScope }})</span></span>
              </label>
              <div v-if="!admin.roles.length" class="role-dd-empty">暂无角色</div>
            </div>
          </div>
        </div>
      </div>
      <template #footer>
        <button class="btn btn-ghost btn-icon" type="button" @click="showEdit=false; roleOpen=false">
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
  height: 24px;
  padding: 0 10px;
  border: 0;
  border-radius: 6px;
  background: transparent;
  color: var(--text-3);
  font-size: 12px;
  cursor: pointer;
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
  overflow: hidden;
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  padding: 0;
}
.table-wrap :deep(.users-vxe) {
  flex: 1;
  min-height: 240px;
}
.cell-strong {
  font-weight: 500;
}
.cell-roles {
  color: var(--text-2);
  font-size: 12px;
}
.cell-time {
  font-size: 11px;
}
.ops {
  display: inline-flex;
  align-items: center;
  gap: 2px;
}
.text-btn {
  display: inline-flex;
  align-items: center;
  gap: 2px;
  height: 22px;
  padding: 0 4px;
  border: none;
  border-radius: 4px;
  background: transparent;
  color: var(--accent-strong);
  font-size: 12px;
  line-height: 1;
  cursor: pointer;
}
.text-btn svg {
  width: 12px;
  height: 12px;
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
.role-dd {
  position: relative;
}
.role-dd-trigger {
  display: flex;
  align-items: center;
  width: 100%;
  text-align: left;
  cursor: pointer;
}
.role-dd-label {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.role-dd-label.placeholder {
  color: var(--text-4);
}
.role-dd-panel {
  position: absolute;
  z-index: 20;
  top: calc(100% + 4px);
  left: 0;
  right: 0;
  max-height: 220px;
  overflow: auto;
  padding: 6px;
  border: 1px solid var(--border);
  border-radius: var(--radius-md);
  background: var(--bg-2);
  box-shadow: var(--shadow-modal);
}
[data-theme='light'] .role-dd-panel {
  background: #ffffff;
  border-color: #d8dee8;
}
.role-dd-item {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 8px 10px;
  border-radius: 6px;
  color: var(--text-2);
  cursor: pointer;
}
.role-dd-item:hover,
.role-dd-item.on {
  background: var(--bg-hover);
  color: var(--text-1);
}
.role-dd-empty {
  padding: 12px;
  text-align: center;
  color: var(--text-4);
  font-size: 12px;
}
</style>
