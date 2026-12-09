import type { HistoryResponse } from "../lib/chart/types";

export type FetchHistoryOpts = {
  symbol: string;
  period: string;
  from?: string;
  to?: string;
  limit?: number;
  signal?: AbortSignal;
};

/** GET /api/md/history — bars / tick for charts. */
export async function fetchMdHistory(
  opts: FetchHistoryOpts,
): Promise<HistoryResponse | null> {
  const q = new URLSearchParams();
  q.set("symbol", opts.symbol);
  q.set("period", opts.period);
  if (opts.from) q.set("from", opts.from);
  if (opts.to) q.set("to", opts.to);
  if (opts.limit != null) q.set("limit", String(opts.limit));

  try {
    const res = await fetch(`/api/md/history?${q.toString()}`, {
      signal: opts.signal,
    });
    const body = (await res.json()) as HistoryResponse;
    if (!res.ok && !body?.bars) return body ?? null;
    return body;
  } catch (err) {
    if (err instanceof DOMException && err.name === "AbortError") return null;
    return null;
  }
}
