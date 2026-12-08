/** Shared quote formatting helpers for markets UI. */

export function formatPrice(v: number | null | undefined): string {
  if (v == null || Number.isNaN(Number(v))) return "—";
  const n = Number(v);
  if (Number.isInteger(n)) return String(n);
  return n.toFixed(Math.abs(n) >= 100 ? 1 : 2);
}

export function formatVol(v: number | null | undefined): string {
  if (v == null || Number.isNaN(Number(v))) return "—";
  return String(Math.trunc(Number(v)));
}

export function formatTickTime(ts: string | undefined): string {
  if (!ts) return "—";
  const d = new Date(ts);
  if (Number.isNaN(d.getTime())) return "—";
  return d.toLocaleTimeString("zh-CN", { hour12: false });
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
