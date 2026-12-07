<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useAdminStore } from '@/stores/admin'
import type { MenuNode } from '@/shared/types/admin'
import { deleteMenu, queryMenus, saveMenu } from '@/shared/api/admin'
import ModalDialog from '@/components/common/ModalDialog.vue'
import ConfirmDialog from '@/components/common/ConfirmDialog.vue'
import PaginationBar from '@/components/common/PaginationBar.vue'
import { usePagination } from '@/shared/usePagination'

const admin = useAdminStore()
const qDraft = ref('')
const rows = ref<MenuNode[]>([])
const queryError = ref('')
const querying = ref(false)
const showEdit = ref(false)
const showDel = ref(false)
const editing = ref<MenuNode | null>(null)
const form = reactive<MenuNode>({
  id: '',
  parentId: null,
  code: '',
  title: '',
  menuType: 'menu',
  path: '',
  component: '',
  icon: 'dot',
  order: 10,
  visible: true,
  status: 'active',
  permissionCode: '',
})

const roots = computed(() =>
  rows.value
    .filter((m) => !m.parentId)
    .sort((a, b) => a.order - b.order)
    .map((m) => ({
      ...m,
      children: rows.value.filter((c) => c.parentId === m.id).sort((a, b) => a.order - b.order),
    })),
)

const flat = computed(() => {
  const out: Array<MenuNode & { depth: number }> = []
  for (const r of roots.value) {
    out.push({ ...r, depth: 0 })
    for (const c of r.children || []) out.push({ ...c, depth: 1 })
    // buttons / deeper nodes not attached as child of root
    const attached = new Set([r.id, ...(r.children || []).map((c) => c.id)])
    for (const orphan of rows.value) {
      if (orphan.parentId && !attached.has(orphan.id) && attached.has(orphan.parentId)) {
        out.push({ ...orphan, depth: 2 })
        attached.add(orphan.id)
      }
    }
  }
  const leftovers = rows.value.filter((m) => !out.some((x) => x.id === m.id))
  for (const m of leftovers) out.push({ ...m, depth: m.parentId ? 1 : 0 })
  return out
})

const { page, pageSize, pageCount, total, paged, setPage, setPageSize } = usePagination(flat, 30)
const tableData = computed(() => paged.value)
const parentOptions = computed(() => rows.value.filter((m) => m.menuType !== 'button'))

async function runQuery() {
  querying.value = true
  queryError.value = ''
  try {
    rows.value = await queryMenus({ q: qDraft.value })
    admin.menus = rows.value
    setPage(1)
  } catch {
    rows.value = []
    queryError.value = '菜单查询失败，请确认 Studio API 已启动'
  } finally {
    querying.value = false
  }
}

onMounted(() => {
  void runQuery()
})
watch(qDraft, () => setPage(1))

function openCreate(parentId: string | null = null) {
  editing.value = null
  Object.assign(form, {
    id: '',
    parentId,
    code: '',
    title: '',
    menuType: parentId ? 'menu' : 'directory',
    path: '',
    component: '',
    icon: 'dot',
    order: 10,
    visible: true,
    status: 'active',
    permissionCode: '',
  })
  showEdit.value = true
}
function openEdit(row: MenuNode) {
  editing.value = row
  Object.assign(form, { ...row })
  showEdit.value = true
}
async function save() {
  if (!form.code.trim() || !form.title.trim()) return
  queryError.value = ''
  try {
    await saveMenu({
      ...form,
      parentId: form.parentId || null,
      permissionCode: form.permissionCode || '',
    })
    showEdit.value = false
    await runQuery()
    await admin.loadRbac()
  } catch {
    queryError.value = '保存菜单失败'
  }
}
function askDel(row: MenuNode) {
  editing.value = row
  showDel.value = true
}
async function confirmDel() {
  if (!editing.value) return
  queryError.value = ''
  try {
    await deleteMenu(editing.value.id)
    showDel.value = false
    await runQuery()
    await admin.loadRbac()
  } catch {
    queryError.value = '删除菜单失败'
    showDel.value = false
  }
}
</script>

<template>
  <div class="page">
    <div class="toolbar">
      <div class="search-box"><span class="icon">⌕</span><input class="input" v-model="qDraft" placeholder="搜索菜单标题 / 路径 / 权限码" @keyup.enter="runQuery" /></div>
      <button class="btn btn-ghost btn-sm" type="button" :disabled="querying" @click="runQuery">查询</button>
      <button class="btn btn-primary btn-sm" type="button" @click="openCreate(null)">新建根菜单</button>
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
        empty-text="无匹配菜单"
      >
        <vxe-column field="title" title="标题" min-width="180">
          <template #default="{ row }">
            <span class="indent" :style="{ paddingLeft: row.depth * 18 + 'px' }">{{ row.depth ? '└ ' : '' }}{{ row.title }}</span>
          </template>
        </vxe-column>
        <vxe-column field="code" title="编码" min-width="120">
          <template #default="{ row }"><span class="mono">{{ row.code }}</span></template>
        </vxe-column>
        <vxe-column field="path" title="路径" min-width="140">
          <template #default="{ row }"><span class="mono">{{ row.path || '—' }}</span></template>
        </vxe-column>
        <vxe-column field="menuType" title="类型" width="100" align="center">
          <template #default="{ row }"><span class="tag tag-accent">{{ row.menuType }}</span></template>
        </vxe-column>
        <vxe-column field="order" title="排序" width="70" align="right" />
        <vxe-column field="visible" title="可见" width="80" align="center">
          <template #default="{ row }">
            <span class="tag" :class="row.visible ? 'tag-green' : 'tag-gray'">{{ row.visible ? '显示' : '隐藏' }}</span>
          </template>
        </vxe-column>
        <vxe-column field="permissionCode" title="权限码" min-width="140">
          <template #default="{ row }"><span class="mono muted">{{ row.permissionCode || '—' }}</span></template>
        </vxe-column>
        <vxe-column title="操作" width="210" fixed="right">
          <template #default="{ row }">
            <button class="btn btn-ghost btn-sm" type="button" @click="openEdit(row)">编辑</button>
            <button v-if="row.menuType !== 'button'" class="btn btn-ghost btn-sm" type="button" @click="openCreate(row.id)">子菜单</button>
            <button class="btn btn-danger btn-sm" type="button" @click="askDel(row)">删除</button>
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

    <ModalDialog v-if="showEdit" :title="editing ? '编辑菜单' : '新建菜单'" @close="showEdit=false">
      <div class="form-grid">
        <div class="field"><label>标题</label><input class="input" v-model="form.title" /></div>
        <div class="field"><label>编码</label><input class="input" v-model="form.code" placeholder="system.users" /></div>
        <div class="field"><label>路径</label><input class="input" v-model="form.path" placeholder="/system/..." /></div>
        <div class="field"><label>类型</label>
          <select class="select" v-model="form.menuType">
            <option value="directory">directory</option>
            <option value="menu">menu</option>
            <option value="button">button</option>
          </select>
        </div>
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
        <div class="field"><label>状态</label>
          <select class="select" v-model="form.status"><option value="active">启用</option><option value="disabled">停用</option></select>
        </div>
        <div class="field full"><label>绑定权限码</label><input class="input" v-model="form.permissionCode" placeholder="system:user:list" /></div>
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

    <ConfirmDialog v-if="showDel" message="确认删除该菜单？子菜单会一并软删除。" @cancel="showDel=false" @confirm="confirmDel" />
  </div>
</template>

<style scoped>
.page { display:flex; flex-direction:column; gap:10px; min-height:100%; height:100%; }
.table-wrap { overflow:hidden; flex:1; min-height:0; display:flex; flex-direction:column; padding:0; }
.table-wrap :deep(.mx-vxe) { flex:1; min-height:240px; }
.error-line { margin:0; color:var(--danger, #c44); font-size:12px; }
</style>
