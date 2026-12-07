export type ResearchHealth = {
  status: string
  service: string
  version?: string
}

const base = import.meta.env.VITE_RESEARCH_API_BASE ?? '/research-api'

export async function fetchResearchHealth(): Promise<ResearchHealth> {
  const res = await fetch(`${base}/health`)
  if (!res.ok) {
    throw new Error(`research health ${res.status}`)
  }
  return (await res.json()) as ResearchHealth
}
