/** Types for C++ Monitor API (architecture §11). No CTP endpoints here. */
export type MonitorSnapshot = {
  positions?: unknown[]
  cash?: number
  connected?: boolean
}

const base = import.meta.env.VITE_MONITOR_API_BASE ?? '/monitor-api'

export async function fetchMonitorHealth(): Promise<unknown> {
  const res = await fetch(`${base}/health`)
  if (!res.ok) {
    throw new Error(`monitor health ${res.status}`)
  }
  return res.json()
}
