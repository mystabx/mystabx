<script setup lang="ts">
import { computed, reactive, ref, watch } from 'vue'
import { useAdminStore } from '@/stores/admin'
import type { FieldDef } from '@/shared/types/admin'
import ModalDialog from '@/components/common/ModalDialog.vue'
import ConfirmDialog from '@/components/common/ConfirmDialog.vue'
import PaginationBar from '@/components/common/PaginationBar.vue'
import { usePagination } from '@/shared/usePagination'

const admin = useAdminStore()
const q = ref('')
const moduleFilter = ref('全部')
const showEdit = ref(false)
const showDel = ref(false)
const editing = ref<FieldDef | null>(null)
const enumText = ref('')
const form = reactive<FieldDef>({
  id: '', key: '', name: '', type: 'string', module: '系统', required: false, enumValues: [], description: '',
})

const modules = computed(() => ['全部', ...Array.from(new Set(admin.fields.map((f) => f.module)))])
const filtered = computed(() =>
  admin.fields.filter((f) => {
    if (moduleFilter.value !== '全部' && f.module !== moduleFilter.value) return false
    const s = q.value.trim().toLowerCase()
    if (!s) return true
    return [f.key, f.name, f.description, f.module].join(' ').toLowerCase().includes(s)
  }),
)
const { page, pageSize, pageCount, total, paged, setPage, setPageSize } = usePagination(filtered, 30)
watch([q, moduleFilter], () => setPage(1))

function openCreate() {
  editing.value = null
  Object.assign(form, { id: '', key: '', name: '', type: 'string', module: '系统', required: false, enumValues: [], description: '' })
  enumText.value = ''
  showEdit.value = true
}
function openEdit(row: FieldDef) {
  editing.value = row
  Object.assign(form, { ...row, enumValues: [...row.enumValues] })
  enumText.value = row.enumValues.join(', ')
  showEdit.value = true
}
function save() {
  if (!form.key.trim() || !form.name.trim()) return
  const enums = enumText.value.split(/[,，]/).map((x) => x.trim()).filter(Boolean)
  admin.upsertField({
    ...form,
    id: form.id || `f_${Date.now().toString(36)}`,
    enumValues: form.type === 'enum' ? enums : [],
  })
  showEdit.value = false
}
function askDel(row: FieldDef) {
  editing.value = row
  showDel.value = true
}
function confirmDel() {
  if (editing.value) admin.removeField(editing.value.id)
  showDel.value = false
}
</script>

<template>
  <div class="page">
    <div class="toolbar">
      <div class="chip-row">
        <button v-for="m in modules" :key="m" class="chip" :class="{ active: moduleFilter===m }" type="button" @click="moduleFilter=m">{{ m }}</button>
      </div>
      <div class="search-box"><span class="icon">⌕</span><input class="input" v-model="q" placeholder="搜索字段 key / 名称" /></div>
      <button class="btn btn-primary btn-sm" type="button" @click="openCreate">新建字段</button>
    </div>

    <div class="card table-wrap">
      <table class="data-table">
        <thead>
          <tr><th>Key</th><th>名称</th><th>类型</th><th>模块</th><th>必填</th><th>枚举值</th><th>说明</th><th>操作</th></tr>
        </thead>
        <tbody>
          <tr v-for="row in paged" :key="row.id">
            <td class="mono">{{ row.key }}</td>
            <td>{{ row.name }}</td>
            <td><span class="tag tag-accent">{{ row.type }}</span></td>
            <td>{{ row.module }}</td>
            <td>{{ row.required ? '是' : '否' }}</td>
            <td class="muted">{{ row.enumValues.length ? row.enumValues.join(', ') : '—' }}</td>
            <td class="muted">{{ row.description }}</td>
            <td>
              <button class="btn btn-ghost btn-sm" type="button" @click="openEdit(row)">编辑</button>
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

    <ModalDialog v-if="showEdit" :title="editing ? '编辑字段' : '新建字段'" @close="showEdit=false">
      <div class="form-grid">
        <div class="field"><label>Key</label><input class="input" v-model="form.key" placeholder="module.field" /></div>
        <div class="field"><label>名称</label><input class="input" v-model="form.name" /></div>
        <div class="field"><label>类型</label>
          <select class="select" v-model="form.type">
            <option value="string">string</option>
            <option value="number">number</option>
            <option value="boolean">boolean</option>
            <option value="enum">enum</option>
            <option value="json">json</option>
          </select>
        </div>
        <div class="field"><label>模块</label><input class="input" v-model="form.module" /></div>
        <div class="field"><label>必填</label>
          <select class="select" v-model="form.required"><option :value="true">是</option><option :value="false">否</option></select>
        </div>
        <div class="field full" v-if="form.type==='enum'">
          <label>枚举值（逗号分隔）</label>
          <input class="input" v-model="enumText" placeholder="观察, 持仓, 回测" />
        </div>
        <div class="field full"><label>说明</label><textarea class="textarea" v-model="form.description" /></div>
      </div>
      <template #footer>
        <button class="btn btn-ghost" type="button" @click="showEdit=false">取消</button>
        <button class="btn btn-primary" type="button" @click="save">保存</button>
      </template>
    </ModalDialog>

    <ConfirmDialog v-if="showDel" message="确认删除该字段定义？" @cancel="showDel=false" @confirm="confirmDel" />
  </div>
</template>

<style scoped>
.page { display:flex; flex-direction:column; gap:10px; min-height:100%; }
.table-wrap { overflow:auto; flex:1; }
</style>
