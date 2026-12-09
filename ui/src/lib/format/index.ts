/** Unified price / qty / pct formatters for markets & trading UI. */

const priceCache = new Map<string, string>();
const PRICE_CACHE_MAX = 2048;

export function formatPrice(
  v: number | null | undefined,
  precision?: number,
): string {
  if (v == null || Number.isNaN(Number(v))) return "—";
  const n = Number(v);
  const key = `${n}|${precision ?? ""}`;
  const hit = priceCache.get(key);
  if (hit != null) return hit;
  let out: string;
  if (precision != null && precision >= 0) out = n.toFixed(precision);
  else if (Number.isInteger(n)) out = String(n);
  else out = n.toFixed(Math.abs(n) >= 100 ? 1 : 2);
  if (priceCache.size >= PRICE_CACHE_MAX) priceCache.clear();
  priceCache.set(key, out);
  return out;
}

export function formatVol(v: number | null | undefined): string {
  if (v == null || Number.isNaN(Number(v))) return "—";
  const n = Math.trunc(Number(v));
  if (Math.abs(n) >= 10000) return `${(n / 10000).toFixed(1)}万`;
  return String(n);
}

export function formatTickTime(ts: string | undefined): string {
  if (!ts) return "—";
  const d = new Date(ts);
  if (Number.isNaN(d.getTime())) return "—";
  return d.toLocaleTimeString("zh-CN", { hour12: false });
}

export function formatSigned(
  v: number | null | undefined,
  digits = 1,
): string {
  if (v == null || Number.isNaN(Number(v))) return "—";
  const n = Number(v);
  const sign = n > 0 ? "+" : "";
  return `${sign}${n.toFixed(digits)}`;
}

export function formatPct(v: number | null | undefined): string {
  if (v == null || Number.isNaN(Number(v))) return "—";
  const n = Number(v);
  const sign = n > 0 ? "+" : "";
  return `${sign}${n.toFixed(2)}%`;
}

/** Domestic futures: red up / green down. Class names only — no amount when no prev. */
export function tickDir(
  last: number | null | undefined,
  prev: number | null | undefined,
): "" | "chg-up" | "chg-down" | "chg-flat" {
  if (last == null || prev == null) return "";
  if (last > prev) return "chg-up";
  if (last < prev) return "chg-down";
  return "chg-flat";
}

export function spread(
  bid: number | null | undefined,
  ask: number | null | undefined,
): string {
  if (bid == null || ask == null) return "—";
  const s = Number(ask) - Number(bid);
  if (Number.isNaN(s)) return "—";
  return formatPrice(s);
}

export type SessionChange = {
  abs: number | null;
  pct: number | null;
  dir: "" | "chg-up" | "chg-down" | "chg-flat";
};

/** Change vs an explicit baseline (昨结 / 昨收 / 会话首笔). */
export function sessionChange(
  last: number | null | undefined,
  base: number | null | undefined,
): SessionChange {
  if (last == null || base == null || base === 0) {
    return { abs: null, pct: null, dir: "" };
  }
  const abs = Number(last) - Number(base);
  const pct = (abs / Number(base)) * 100;
  return { abs, pct, dir: tickDir(last, base) };
}

export type QuoteLike = {
  last?: number | null;
  preSettle?: number | null;
  preClose?: number | null;
  open?: number | null;
  high?: number | null;
  low?: number | null;
};

function finiteOrNull(v: number | null | undefined): number | null {
  if (v == null || !Number.isFinite(Number(v))) return null;
  return Number(v);
}

/** 昨结, then 昨收, then the session's first last. Zero is not a price. */
export function quoteBaseline(
  quote: QuoteLike | null | undefined,
  sessionBase: number | null | undefined,
): number | null {
  const pre = finiteOrNull(quote?.preSettle);
  if (pre != null && pre !== 0) return pre;
  const prevClose = finiteOrNull(quote?.preClose);
  if (prevClose != null && prevClose !== 0) return prevClose;
  const session = finiteOrNull(sessionBase);
  if (session != null && session !== 0) return session;
  return null;
}

export function quoteChange(
  quote: QuoteLike | null | undefined,
  sessionBase: number | null | undefined,
): SessionChange {
  return sessionChange(quote?.last, quoteBaseline(quote, sessionBase));
}

/** Exchange field when it is a real price; otherwise the session fallback. */
export function preferPrice(
  primary: number | null | undefined,
  fallback: number | null | undefined,
): number | null {
  const main = finiteOrNull(primary);
  if (main != null && main !== 0) return main;
  return finiteOrNull(fallback);
}
