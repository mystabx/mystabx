<script setup lang="ts">
import { computed, reactive, ref, watch } from 'vue'
import { useAdminStore } from '@/stores/admin'
import type { MenuNode } from '@/shared/types/admin'
import ModalDialog from '@/components/common/ModalDialog.vue'
import ConfirmDialog from '@/components/common/ConfirmDialog.vue'
import PaginationBar from '@/components/common/PaginationBar.vue'
import { usePagination } from '@/shared/usePagination'

const admin = useAdminStore()
const q = ref('')
const showEdit = ref(false)
const showDel = ref(false)
const editing = ref<MenuNode | null>(null)
const form = reactive<MenuNode>({
  id: '', parentId: null, title: '', path: '', icon: 'dot', order: 10, visible: true, permissionCode: '',
})

const roots = computed(() =>
  admin.menus
    .filter((m) => !m.parentId)
    .sort((a, b) => a.order - b.order)
    .map((m) => ({
      ...m,
      children: admin.menus.filter((c) => c.parentId === m.id).sort((a, b) => a.order - b.order),
    })),
)

const flat = computed(() => {
  const out: Array<MenuNode & { depth: number }> = []
  for (const r of roots.value) {
    out.push({ ...r, depth: 0 })
    for (const c of r.children || []) out.push({ ...c, depth: 1 })
  }
  const s = q.value.trim().toLowerCase()
  if (!s) return out
  return out.filter((m) => [m.title, m.path, m.permissionCode || ''].join(' ').toLowerCase().includes(s))
})
const { page, pageSize, pageCount, total, paged, setPage, setPageSize } = usePagination(flat, 30)
watch(q, () => setPage(1))

const parentOptions = computed(() => admin.menus.filter((m) => !m.parentId))

function openCreate(parentId: string | null = null) {
  editing.value = null
  Object.assign(form, { id: '', parentId, title: '', path: '', icon: 'dot', order: 10, visible: true, permissionCode: '' })
  showEdit.value = true
}
function openEdit(row: MenuNode) {
  editing.value = row
  Object.assign(form, { ...row })
  showEdit.value = true
}
function save() {
  if (!form.title.trim() || !form.path.trim()) return
  admin.upsertMenu({ ...form, id: form.id || `m_${Date.now().toString(36)}`, parentId: form.parentId || null })
  showEdit.value = false
}
function askDel(row: MenuNode) {
  editing.value = row
  showDel.value = true
}
function confirmDel() {
  if (editing.value) admin.removeMenu(editing.value.id)
  showDel.value = false
}
</script>

<template>
  <div class="page">
    <div class="toolbar">
      <div class="search-box"><span class="icon">⌕</span><input class="input" v-model="q" placeholder="搜索菜单标题 / 路径" /></div>
      <button class="btn btn-primary btn-sm" type="button" @click="openCreate(null)">新建根菜单</button>
    </div>

    <div class="card table-wrap">
      <table class="data-table">
        <thead>
          <tr><th>标题</th><th>路径</th><th>图标</th><th class="num">排序</th><th>可见</th><th>权限码</th><th>操作</th></tr>
        </thead>
        <tbody>
          <tr v-for="row in paged" :key="row.id">
            <td>
              <span class="indent" :style="{ paddingLeft: row.depth * 18 + 'px' }">{{ row.depth ? '└ ' : '' }}{{ row.title }}</span>
            </td>
            <td class="mono">{{ row.path }}</td>
            <td>{{ row.icon }}</td>
            <td class="num">{{ row.order }}</td>
            <td><span class="tag" :class="row.visible ? 'tag-green' : 'tag-gray'">{{ row.visible ? '显示' : '隐藏' }}</span></td>
            <td class="mono muted">{{ row.permissionCode || '—' }}</td>
            <td>
              <button class="btn btn-ghost btn-sm" type="button" @click="openEdit(row)">编辑</button>
              <button v-if="!row.parentId" class="btn btn-ghost btn-sm" type="button" @click="openCreate(row.id)">子菜单</button>
              <button class="btn btn-danger btn-sm" type="button" @click="askDel(row)">删除</button>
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

    <ModalDialog v-if="showEdit" :title="editing ? '编辑菜单' : '新建菜单'" @close="showEdit=false">
      <div class="form-grid">
        <div class="field"><label>标题</label><input class="input" v-model="form.title" /></div>
        <div class="field"><label>路径</label><input class="input" v-model="form.path" placeholder="/system/..." /></div>
        <div class="field"><label>父菜单</label>
          <select class="select" v-model="form.parentId">
            <option :value="null">（根）</option>
            <option v-for="p in parentOptions" :key="p.id" :value="p.id">{{ p.title }}</option>
          </select>
        </div>
        <div class="field"><label>图标</label><input class="input" v-model="form.icon" /></div>
        <div class="field"><label>排序</label><input class="input" type="number" v-model.number="form.order" /></div>
        <div class="field"><label>可见</label>
          <select class="select" v-model="form.visible"><option :value="true">显示</option><option :value="false">隐藏</option></select>
        </div>
        <div class="field full"><label>绑定权限码</label><input class="input" v-model="form.permissionCode" placeholder="rbac:admin" /></div>
      </div>
      <template #footer>
        <button class="btn btn-ghost" type="button" @click="showEdit=false">取消</button>
        <button class="btn btn-primary" type="button" @click="save">保存</button>
      </template>
    </ModalDialog>

    <ConfirmDialog v-if="showDel" message="确认删除该菜单？子菜单会一并移除。" @cancel="showDel=false" @confirm="confirmDel" />
  </div>
</template>

<style scoped>
.page { display:flex; flex-direction:column; gap:10px; min-height:100%; }
.table-wrap { overflow:auto; flex:1; }
</style>
