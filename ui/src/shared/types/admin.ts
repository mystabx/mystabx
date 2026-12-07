export type ThemeMode = 'dark' | 'light'

export type DataScope = 'all' | 'dept_and_children' | 'dept' | 'self' | 'custom'

export interface AuthUser {
  id: string
  username: string
  displayName: string
  roleIds: string[]
  mode: 'solo' | 'institution'
}

/** Derived from sys_menus.permission — no separate sys_permissions table. */
export interface Permission {
  id: string
  code: string
  name: string
  module: string
  menuId: string
  menuCode: string
  menuPath: string
  enabled: boolean
  description: string
}

export interface MenuNode {
  id: string
  parentId: string | null
  code: string
  title: string
  menuType: 'directory' | 'menu' | 'button'
  path: string
  component: string
  icon: string
  order: number
  visible: boolean
  status: 'active' | 'disabled'
  permissionCode?: string
  children?: MenuNode[]
}

export interface Role {
  id: string
  code: string
  name: string
  dataScope: DataScope
  description: string
  permissionCodes: string[]
  menuIds: string[]
  userIds: string[]
  builtin?: boolean
}

export interface SysUser {
  id: string
  username: string
  displayName: string
  email: string
  status: 'active' | 'disabled'
  roleIds: string[]
  mode: 'solo' | 'institution'
  lastLoginAt?: string
}

export interface AuditLog {
  id: string
  time: string
  actor: string
  action: string
  target: string
  result: 'success' | 'denied' | 'error'
  traceId: string
  detail: string
}

export interface FieldDef {
  id: string
  key: string
  name: string
  type: 'string' | 'number' | 'boolean' | 'enum' | 'json'
  module: string
  required: boolean
  enumValues: string[]
  description: string
}

export interface WatchRow {
  id: string
  symbol: string
  name: string
  exchange: string
  last: number
  changePct: number
  bias: number
  volume: number
  openInterest: number
  status: '观察' | '持仓' | '回测' | '仿真'
  rulesPass: number
  rulesTotal: number
  spark: number[]
}
