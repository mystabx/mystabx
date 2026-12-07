<script setup lang="ts">
import { computed, reactive, ref, watch } from 'vue'
import { useAdminStore } from '@/stores/admin'
import type { Permission } from '@/shared/types/admin'
import ModalDialog from '@/components/common/ModalDialog.vue'
import ConfirmDialog from '@/components/common/ConfirmDialog.vue'
import PaginationBar from '@/components/common/PaginationBar.vue'
import { usePagination } from '@/shared/usePagination'

const admin = useAdminStore()
const q = ref('')
const moduleFilter = ref('全部')
const showEdit = ref(false)
const showDel = ref(false)
const editing = ref<Permission | null>(null)
const form = reactive<Permission>({
  id: '', code: '', name: '', module: '系统', action: 'read', description: '', enabled: true,
})

const modules = computed(() => ['全部', ...Array.from(new Set(admin.permissions.map((p) => p.module)))])
const filtered = computed(() =>
  admin.permissions.filter((p) => {
    if (moduleFilter.value !== '全部' && p.module !== moduleFilter.value) return false
    const s = q.value.trim().toLowerCase()
    if (!s) return true
    return [p.code, p.name, p.description, p.module].join(' ').toLowerCase().includes(s)
  }),
)
const { page, pageSize, pageCount, total, paged, setPage, setPageSize } = usePagination(filtered, 30)
watch([q, moduleFilter], () => setPage(1))

function openCreate() {
  editing.value = null
  Object.assign(form, { id: '', code: '', name: '', module: '系统', action: 'read', description: '', enabled: true })
  showEdit.value = true
}
function openEdit(row: Permission) {
  editing.value = row
  Object.assign(form, { ...row })
  showEdit.value = true
}
function save() {
  if (!form.code.trim() || !form.name.trim()) return
  admin.upsertPermission({ ...form, id: form.id || `p_${Date.now().toString(36)}` })
  showEdit.value = false
}
function askDel(row: Permission) {
  editing.value = row
  showDel.value = true
}
function confirmDel() {
  if (editing.value) admin.removePermission(editing.value.id)
  showDel.value = false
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
        <input class="input" v-model="q" placeholder="搜索权限码 / 名称" />
      </div>
      <button class="btn btn-primary btn-sm" type="button" @click="openCreate">新建权限</button>
    </div>

    <div class="card table-wrap">
      <table class="data-table">
        <thead>
          <tr>
            <th>权限码</th><th>名称</th><th>模块</th><th>动作</th><th>状态</th><th>说明</th><th>操作</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="row in paged" :key="row.id">
            <td class="mono">{{ row.code }}</td>
            <td>{{ row.name }}</td>
            <td>{{ row.module }}</td>
            <td><span class="tag tag-accent">{{ row.action }}</span></td>
            <td><span class="tag" :class="row.enabled ? 'tag-green' : 'tag-gray'">{{ row.enabled ? '启用' : '停用' }}</span></td>
            <td class="muted">{{ row.description }}</td>
            <td>
              <button class="btn btn-ghost btn-sm" type="button" @click="openEdit(row)">编辑</button>
              <button class="btn btn-danger btn-sm" type="button" @click="askDel(row)">删除</button>
            </td>
          </tr>
        </tbody>
      </table>
      <div v-if="!filtered.length" class="empty">无匹配权限</div>
    </div>

    <PaginationBar
      :page="page"
      :page-size="pageSize"
      :total="total"
      :page-count="pageCount"
      @update:page="setPage"
      @update:page-size="setPageSize"
    />

    <ModalDialog v-if="showEdit" :title="editing ? '编辑权限' : '新建权限'" @close="showEdit = false">
      <div class="form-grid">
        <div class="field"><label>权限码</label><input class="input" v-model="form.code" placeholder="module:action" /></div>
        <div class="field"><label>名称</label><input class="input" v-model="form.name" /></div>
        <div class="field"><label>模块</label><input class="input" v-model="form.module" /></div>
        <div class="field"><label>动作</label>
          <select class="select" v-model="form.action">
            <option>read</option><option>write</option><option>execute</option><option>admin</option>
          </select>
        </div>
        <div class="field full"><label>说明</label><textarea class="textarea" v-model="form.description" /></div>
        <div class="field"><label>启用</label>
          <select class="select" v-model="form.enabled">
            <option :value="true">是</option><option :value="false">否</option>
          </select>
        </div>
      </div>
      <template #footer>
        <button class="btn btn-ghost" type="button" @click="showEdit = false">取消</button>
        <button class="btn btn-primary" type="button" @click="save">保存</button>
      </template>
    </ModalDialog>

    <ConfirmDialog v-if="showDel" message="确认删除该权限点？角色中的引用需另行清理。" @cancel="showDel=false" @confirm="confirmDel" />
  </div>
</template>

<style scoped>
.page { display: flex; flex-direction: column; gap: 10px; min-height: 100%; }
.table-wrap { overflow: auto; flex: 1; }
</style>
