export type StudioHealth = {
  status: string
  service?: string
  version?: string
}

/** Prefer VITE_STUDIO_API_BASE; Mac vite proxy defaults to /studio-api. */
export const studio_api_url = import.meta.env.VITE_STUDIO_API_BASE ?? '/studio-api'

export function studioApiUrl(path: string) {
  const p = path.startsWith('/') ? path : `/${path}`
  return `${studio_api_url}${p}`
}

export async function studioFetch<T>(path: string, init?: RequestInit): Promise<T> {
  const res = await fetch(studioApiUrl(path), {
    ...init,
    headers: {
      'Content-Type': 'application/json',
      ...(init?.headers || {}),
    },
  })
  if (!res.ok) throw new Error(`studio api ${res.status}`)
  return res.json() as Promise<T>
}

export async function fetchStudioHealth(): Promise<StudioHealth> {
  const res = await fetch(studioApiUrl('/health'))
  if (!res.ok) throw new Error(`studio health ${res.status}`)
  return (await res.json()) as StudioHealth
}
