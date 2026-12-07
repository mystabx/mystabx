import type { SysUser } from '@/shared/types/admin'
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
