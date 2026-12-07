import { defineStore } from 'pinia'
import { ref } from 'vue'
import type { Permission, MenuNode, Role, SysUser, AuditLog, FieldDef } from '@/shared/types/admin'
import {
  queryMenus,
  queryPermissions,
  queryRoles,
} from '@/shared/api/admin'
import {
  auditLogs as seedAudit,
  fields as seedFields,
  users as seedUsers,
} from '@/mocks/seed'

function clone<T>(v: T): T {
  return JSON.parse(JSON.stringify(v)) as T
}

export const useAdminStore = defineStore('admin', () => {
  const permissions = ref<Permission[]>([])
  const menus = ref<MenuNode[]>([])
  const roles = ref<Role[]>([])
  const users = ref<SysUser[]>(clone(seedUsers))
  const auditLogs = ref<AuditLog[]>(clone(seedAudit))
  const fields = ref<FieldDef[]>(clone(seedFields))
  const rbacLoaded = ref(false)
  const rbacError = ref('')

  async function loadRbac() {
    rbacError.value = ''
    try {
      const [roleRows, menuRows, permRows] = await Promise.all([
        queryRoles(),
        queryMenus(),
        queryPermissions(),
      ])
      roles.value = roleRows
      menus.value = menuRows
      permissions.value = permRows
      rbacLoaded.value = true
    } catch {
      roles.value = []
      menus.value = []
      permissions.value = []
      rbacError.value = 'RBAC 加载失败，请确认 Studio API 已启动且 platform.db 可读写'
      rbacLoaded.value = false
    }
  }

  function upsertField(row: FieldDef) {
    const i = fields.value.findIndex((x) => x.id === row.id)
    if (i >= 0) fields.value[i] = row
    else fields.value.unshift({ ...row, id: row.id || `f_${Math.random().toString(36).slice(2, 8)}` })
  }
  function removeField(id: string) {
    fields.value = fields.value.filter((x) => x.id !== id)
  }

  return {
    permissions,
    menus,
    roles,
    users,
    auditLogs,
    fields,
    rbacLoaded,
    rbacError,
    loadRbac,
    upsertField,
    removeField,
  }
})
