import { defineStore } from 'pinia'
import { ref } from 'vue'
import type { Permission, MenuNode, Role, SysUser, AuditLog, FieldDef } from '@/shared/types/admin'
import {
  permissions as seedPerms,
  menus as seedMenus,
  roles as seedRoles,
  users as seedUsers,
  auditLogs as seedAudit,
  fields as seedFields,
} from '@/mocks/seed'

function clone<T>(v: T): T {
  return JSON.parse(JSON.stringify(v)) as T
}

export const useAdminStore = defineStore('admin', () => {
  const permissions = ref<Permission[]>(clone(seedPerms))
  const menus = ref<MenuNode[]>(clone(seedMenus))
  const roles = ref<Role[]>(clone(seedRoles))
  const users = ref<SysUser[]>(clone(seedUsers))
  const auditLogs = ref<AuditLog[]>(clone(seedAudit))
  const fields = ref<FieldDef[]>(clone(seedFields))

  function uid(prefix: string) {
    return `${prefix}_${Math.random().toString(36).slice(2, 8)}`
  }

  function upsertPermission(row: Permission) {
    const i = permissions.value.findIndex((x) => x.id === row.id)
    if (i >= 0) permissions.value[i] = row
    else permissions.value.unshift({ ...row, id: row.id || uid('p') })
  }
  function removePermission(id: string) {
    permissions.value = permissions.value.filter((x) => x.id !== id)
  }

  function upsertMenu(row: MenuNode) {
    const i = menus.value.findIndex((x) => x.id === row.id)
    if (i >= 0) menus.value[i] = row
    else menus.value.push({ ...row, id: row.id || uid('m') })
  }
  function removeMenu(id: string) {
    menus.value = menus.value.filter((x) => x.id !== id && x.parentId !== id)
  }

  function upsertRole(row: Role) {
    const i = roles.value.findIndex((x) => x.id === row.id)
    if (i >= 0) roles.value[i] = row
    else roles.value.unshift({ ...row, id: row.id || uid('r') })
  }
  function removeRole(id: string) {
    const role = roles.value.find((x) => x.id === id)
    if (role?.builtin) return false
    roles.value = roles.value.filter((x) => x.id !== id)
    return true
  }

  function upsertUser(row: SysUser) {
    const i = users.value.findIndex((x) => x.id === row.id)
    if (i >= 0) users.value[i] = row
    else users.value.unshift({ ...row, id: row.id || uid('u') })
  }
  function removeUser(id: string) {
    if (id === 'u1') return false
    users.value = users.value.filter((x) => x.id !== id)
    return true
  }

  function upsertField(row: FieldDef) {
    const i = fields.value.findIndex((x) => x.id === row.id)
    if (i >= 0) fields.value[i] = row
    else fields.value.unshift({ ...row, id: row.id || uid('f') })
  }
  function removeField(id: string) {
    fields.value = fields.value.filter((x) => x.id !== id)
  }

  return {
    permissions, menus, roles, users, auditLogs, fields,
    upsertPermission, removePermission,
    upsertMenu, removeMenu,
    upsertRole, removeRole,
    upsertUser, removeUser,
    upsertField, removeField,
  }
})
