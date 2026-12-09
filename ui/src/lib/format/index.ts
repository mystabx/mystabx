/** Unified price / qty / pct formatters for markets & trading UI. */

export function formatPrice(
  v: number | null | undefined,
  precision?: number,
): string {
  if (v == null || Number.isNaN(Number(v))) return "—";
  const n = Number(v);
  if (precision != null && precision >= 0) return n.toFixed(precision);
  if (Number.isInteger(n)) return String(n);
  return n.toFixed(Math.abs(n) >= 100 ? 1 : 2);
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

/** Change vs session baseline (first last seen). No pre_settle in tick envelope. */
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
