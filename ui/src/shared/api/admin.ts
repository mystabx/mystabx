import type { DataScope, MenuNode, Permission, Role, SysUser } from '@/shared/types/admin'
import { studioFetch } from '@/shared/api/studio'

type ApiUser = {
  id: string
  username: string
  display_name: string
  email: string
  status: 'active' | 'disabled'
  role_ids: string[]
  mode: 'solo' | 'institution'
  last_login_at?: string | null
}

type ApiRole = {
  id: string
  code: string
  name: string
  description: string
  data_scope: DataScope
  menu_ids: string[]
  user_ids: string[]
  permission_codes: string[]
  builtin?: boolean
}

type ApiMenu = {
  id: string
  parent_id: string | null
  code: string
  name: string
  menu_type: 'directory' | 'menu' | 'button'
  path: string
  component: string
  permission: string
  icon: string
  sort_order: number
  is_visible: boolean
  status: 'active' | 'disabled'
}

type ApiPermission = {
  id: string
  code: string
  name: string
  module: string
  menu_id: string
  menu_code: string
  menu_path: string
  enabled: boolean
  description: string
}

export type RiskSettings = {
  max_order_volume: number
  max_daily_loss: number
  on_disconnect: 'flatten_only' | 'reject_new'
  authority?: string
}

export type WorkspaceSettings = {
  data_root: string
  monitor_url: string
  studio_api_url: string
}

export type ComplianceEvent = {
  trace_id: string
  time: string
  actor: string
  action: string
  target: string
  result: string
  detail: string
}

export type ComplianceSnapshot = {
  channel: string
  ctp_direct: boolean
  connected: boolean
  order_count: number
  cancel_count: number
  unsupported: string[]
  events: ComplianceEvent[]
}

export type StabilitySession = {
  running: boolean
  phase: string
  sampled: number
  note: string
}

function toUser(row: ApiUser): SysUser {
  return {
    id: row.id,
    username: row.username,
    displayName: row.display_name,
    email: row.email,
    status: row.status,
    roleIds: row.role_ids,
    mode: row.mode,
    lastLoginAt: row.last_login_at || undefined,
  }
}

function fromUser(row: SysUser): ApiUser {
  return {
    id: row.id,
    username: row.username,
    display_name: row.displayName,
    email: row.email,
    status: row.status,
    role_ids: row.roleIds,
    mode: row.mode,
    last_login_at: row.lastLoginAt ?? null,
  }
}

export async function queryUsers(input: { q?: string; mode?: string }): Promise<SysUser[]> {
  const params = new URLSearchParams()
  const q = input.q?.trim()
  if (q) params.set('q', q)
  if (input.mode && input.mode !== '全部') params.set('mode', input.mode)
  const qs = params.toString()
  const data = await studioFetch<{ items: ApiUser[] }>(`/v1/admin/users${qs ? `?${qs}` : ''}`)
  return data.items.map(toUser)
}

export async function saveUser(row: SysUser): Promise<SysUser> {
  const saved = await studioFetch<ApiUser>('/v1/admin/users', {
    method: 'POST',
    body: JSON.stringify(fromUser(row)),
  })
  return toUser(saved)
}

export async function deleteUser(id: string): Promise<void> {
  await studioFetch<{ ok: boolean }>(`/v1/admin/users/${encodeURIComponent(id)}`, {
    method: 'DELETE',
  })
}

function toRole(row: ApiRole): Role {
  return {
    id: row.id,
    code: row.code,
    name: row.name,
    description: row.description,
    dataScope: row.data_scope,
    menuIds: row.menu_ids,
    userIds: row.user_ids,
    permissionCodes: row.permission_codes,
    builtin: row.builtin,
  }
}

function fromRole(row: Role) {
  return {
    id: row.id,
    code: row.code,
    name: row.name,
    description: row.description,
    data_scope: row.dataScope,
    menu_ids: row.menuIds,
  }
}

function toMenu(row: ApiMenu): MenuNode {
  return {
    id: row.id,
    parentId: row.parent_id,
    code: row.code,
    title: row.name,
    menuType: row.menu_type,
    path: row.path || '',
    component: row.component || '',
    icon: row.icon || '',
    order: row.sort_order,
    visible: row.is_visible,
    status: row.status,
    permissionCode: row.permission || undefined,
  }
}

function fromMenu(row: MenuNode) {
  return {
    id: row.id,
    parent_id: row.parentId,
    code: row.code,
    name: row.title,
    menu_type: row.menuType,
    path: row.path,
    component: row.component,
    permission: row.permissionCode || '',
    icon: row.icon,
    sort_order: row.order,
    is_visible: row.visible,
    status: row.status,
  }
}

function toPermission(row: ApiPermission): Permission {
  return {
    id: row.id,
    code: row.code,
    name: row.name,
    module: row.module,
    menuId: row.menu_id,
    menuCode: row.menu_code,
    menuPath: row.menu_path,
    enabled: row.enabled,
    description: row.description,
  }
}

export async function queryRoles(input: { q?: string; dataScope?: string } = {}): Promise<Role[]> {
  const params = new URLSearchParams()
  const q = input.q?.trim()
  if (q) params.set('q', q)
  if (input.dataScope) params.set('data_scope', input.dataScope)
  const qs = params.toString()
  const data = await studioFetch<{ items: ApiRole[] }>(`/v1/admin/roles${qs ? `?${qs}` : ''}`)
  return data.items.map(toRole)
}

export async function saveRole(row: Role): Promise<Role> {
  const saved = await studioFetch<ApiRole>('/v1/admin/roles', {
    method: 'POST',
    body: JSON.stringify(fromRole(row)),
  })
  return toRole(saved)
}

export async function deleteRole(id: string): Promise<void> {
  await studioFetch<{ ok: boolean }>(`/v1/admin/roles/${encodeURIComponent(id)}`, {
    method: 'DELETE',
  })
}

export async function queryMenus(input: { q?: string } = {}): Promise<MenuNode[]> {
  const params = new URLSearchParams()
  const q = input.q?.trim()
  if (q) params.set('q', q)
  const qs = params.toString()
  const data = await studioFetch<{ items: ApiMenu[] }>(`/v1/admin/menus${qs ? `?${qs}` : ''}`)
  return data.items.map(toMenu)
}

export async function saveMenu(row: MenuNode): Promise<MenuNode> {
  const saved = await studioFetch<ApiMenu>('/v1/admin/menus', {
    method: 'POST',
    body: JSON.stringify(fromMenu(row)),
  })
  return toMenu(saved)
}

export async function deleteMenu(id: string): Promise<void> {
  await studioFetch<{ ok: boolean }>(`/v1/admin/menus/${encodeURIComponent(id)}`, {
    method: 'DELETE',
  })
}

export async function queryPermissions(input: { q?: string; module?: string } = {}): Promise<Permission[]> {
  const params = new URLSearchParams()
  const q = input.q?.trim()
  if (q) params.set('q', q)
  if (input.module && input.module !== '全部') params.set('module', input.module)
  const qs = params.toString()
  const data = await studioFetch<{ items: ApiPermission[] }>(
    `/v1/admin/permissions${qs ? `?${qs}` : ''}`,
  )
  return data.items.map(toPermission)
}

export async function savePermission(row: Permission): Promise<Permission> {
  const saved = await studioFetch<ApiPermission>('/v1/admin/permissions', {
    method: 'POST',
    body: JSON.stringify({
      id: row.id,
      code: row.code,
      name: row.name,
      enabled: row.enabled,
    }),
  })
  return toPermission(saved)
}

export async function fetchRiskSettings(): Promise<RiskSettings> {
  return studioFetch<RiskSettings>('/v1/admin/risk')
}

export async function saveRiskSettings(body: RiskSettings): Promise<RiskSettings> {
  return studioFetch<RiskSettings>('/v1/admin/risk', {
    method: 'PUT',
    body: JSON.stringify({
      max_order_volume: body.max_order_volume,
      max_daily_loss: body.max_daily_loss,
      on_disconnect: body.on_disconnect,
    }),
  })
}

export async function fetchWorkspaceSettings(): Promise<WorkspaceSettings> {
  return studioFetch<WorkspaceSettings>('/v1/settings/workspace')
}

export async function saveWorkspaceSettings(body: WorkspaceSettings): Promise<WorkspaceSettings> {
  return studioFetch<WorkspaceSettings>('/v1/settings/workspace', {
    method: 'PUT',
    body: JSON.stringify(body),
  })
}

export async function fetchCompliance(traceId = ''): Promise<ComplianceSnapshot> {
  const params = new URLSearchParams()
  const q = traceId.trim()
  if (q) params.set('trace_id', q)
  const qs = params.toString()
  return studioFetch<ComplianceSnapshot>(`/v1/admin/compliance${qs ? `?${qs}` : ''}`)
}

export async function fetchStability(): Promise<StabilitySession> {
  return studioFetch<StabilitySession>('/v1/admin/stability')
}

export async function setStability(action: 'start' | 'stop'): Promise<StabilitySession> {
  return studioFetch<StabilitySession>('/v1/admin/stability', {
    method: 'POST',
    body: JSON.stringify({ action }),
  })
}
