import type { Health } from "./types";

export async function fetchHealth(): Promise<Health | null> {
  try {
    const res = await fetch("/api/health");
    const body = (await res.json()) as Health;
    if (!res.ok) return body;
    return body;
  } catch {
    return null;
  }
}
