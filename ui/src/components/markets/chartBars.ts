/** Tick → OHLC bar aggregation + polished seed series (主连 continuous stub). */

export type OhlcBar = {
  t: number;
  o: number;
  h: number;
  l: number;
  c: number;
  v: number;
};

export type TimeframeId =
  | "tick"
  | "1m"
  | "5m"
  | "15m"
  | "30m"
  | "1h"
  | "1d";

export const TIMEFRAMES: { id: TimeframeId; label: string; ms: number }[] = [
  { id: "tick", label: "分时", ms: 5_000 },
  { id: "1m", label: "1分", ms: 60_000 },
  { id: "5m", label: "5分", ms: 5 * 60_000 },
  { id: "15m", label: "15分", ms: 15 * 60_000 },
  { id: "30m", label: "30分", ms: 30 * 60_000 },
  { id: "1h", label: "1时", ms: 60 * 60_000 },
  { id: "1d", label: "日线", ms: 24 * 60 * 60_000 },
];

/** K 线面板可选周期（不含分时）；日K 标签对齐自选截图。 */
export const K_TIMEFRAMES: { id: TimeframeId; label: string; ms: number }[] =
  TIMEFRAMES.filter((t) => t.id !== "tick").map((t) =>
    t.id === "1d" ? { ...t, label: "日K" } : t,
  );

export type IndicatorId = "macd" | "vol" | "rsi";

export const INDICATORS: { id: IndicatorId; label: string }[] = [
  { id: "macd", label: "MACD" },
  { id: "vol", label: "VOL" },
  { id: "rsi", label: "RSI" },
];

export function timeframeMs(id: TimeframeId): number {
  return TIMEFRAMES.find((t) => t.id === id)?.ms ?? 60_000;
}

export function isTimeframeId(v: string): v is TimeframeId {
  return TIMEFRAMES.some((t) => t.id === v);
}

export function isIndicatorId(v: string): v is IndicatorId {
  return INDICATORS.some((i) => i.id === v);
}

type PricePoint = { t: number; p: number; v?: number };

/** Aggregate chronological price points into OHLC bars. */
export function aggregateBars(
  points: PricePoint[],
  bucketMs: number,
  maxBars = 48,
): OhlcBar[] {
  if (!points.length) return [];
  const sorted = [...points].sort((a, b) => a.t - b.t);
  const map = new Map<number, OhlcBar>();
  for (const pt of sorted) {
    if (!Number.isFinite(pt.p)) continue;
    const key = Math.floor(pt.t / bucketMs) * bucketMs;
    const cur = map.get(key);
    if (!cur) {
      map.set(key, {
        t: key,
        o: pt.p,
        h: pt.p,
        l: pt.p,
        c: pt.p,
        v: pt.v ?? 1,
      });
    } else {
      cur.h = Math.max(cur.h, pt.p);
      cur.l = Math.min(cur.l, pt.p);
      cur.c = pt.p;
      cur.v += pt.v ?? 1;
    }
  }
  const bars = [...map.values()].sort((a, b) => a.t - b.t);
  return bars.length > maxBars ? bars.slice(-maxBars) : bars;
}

/** Deterministic walk around anchor so chart never looks like an empty dashed box. */
export function seedBars(
  anchor: number,
  count: number,
  bucketMs: number,
  seedKey: string,
): OhlcBar[] {
  if (!Number.isFinite(anchor) || anchor <= 0) return [];
  let h = 2166136261;
  for (let i = 0; i < seedKey.length; i++) {
    h ^= seedKey.charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  const rand = () => {
    h ^= h << 13;
    h ^= h >>> 17;
    h ^= h << 5;
    return (h >>> 0) / 4294967296;
  };
  const now = Date.now();
  const bars: OhlcBar[] = [];
  let px = anchor * (0.992 + rand() * 0.01);
  for (let i = count; i >= 1; i--) {
    const drift = (rand() - 0.48) * anchor * 0.0045;
    const o = px;
    const c = Math.max(1, o + drift);
    const wiggle = anchor * 0.0018 * (0.4 + rand());
    const hi = Math.max(o, c) + wiggle;
    const lo = Math.min(o, c) - wiggle * (0.5 + rand() * 0.5);
    bars.push({
      t: now - i * bucketMs,
      o,
      h: hi,
      l: Math.max(1, lo),
      c,
      v: Math.floor(40 + rand() * 220),
    });
    px = c;
  }
  // Nudge last close toward live anchor.
  const last = bars[bars.length - 1];
  if (last) {
    last.c = anchor;
    last.h = Math.max(last.h, anchor);
    last.l = Math.min(last.l, anchor);
  }
  return bars;
}

export function mergeLiveBars(
  live: OhlcBar[],
  seeded: OhlcBar[],
  minLive = 6,
): { bars: OhlcBar[]; fromTicks: boolean } {
  if (live.length >= minLive) return { bars: live, fromTicks: true };
  if (!seeded.length) return { bars: live, fromTicks: live.length > 0 };
  if (!live.length) return { bars: seeded, fromTicks: false };
  // Prefill with seed, overlay trailing live bars.
  const head = seeded.slice(0, Math.max(0, seeded.length - live.length));
  return { bars: [...head, ...live], fromTicks: false };
}

export function sma(values: number[], period: number): (number | null)[] {
  const out: (number | null)[] = [];
  let sum = 0;
  for (let i = 0; i < values.length; i++) {
    sum += values[i];
    if (i >= period) sum -= values[i - period];
    out.push(i >= period - 1 ? sum / period : null);
  }
  return out;
}

export function ema(values: number[], period: number): (number | null)[] {
  const out: (number | null)[] = [];
  if (!values.length || period < 1) return out;
  const k = 2 / (period + 1);
  let prev: number | null = null;
  for (let i = 0; i < values.length; i++) {
    const v = values[i];
    if (!Number.isFinite(v)) {
      out.push(null);
      continue;
    }
    if (prev == null) {
      if (i < period - 1) {
        out.push(null);
        continue;
      }
      let sum = 0;
      for (let j = i - period + 1; j <= i; j++) sum += values[j];
      prev = sum / period;
      out.push(prev);
      continue;
    }
    prev = v * k + prev * (1 - k);
    out.push(prev);
  }
  return out;
}

export type MacdPoint = {
  dif: number | null;
  dea: number | null;
  hist: number | null;
};

/** Classic MACD(12,26,9) from close series. */
export function computeMacd(
  closes: number[],
  fast = 12,
  slow = 26,
  signal = 9,
): MacdPoint[] {
  const emaFast = ema(closes, fast);
  const emaSlow = ema(closes, slow);
  const dif: (number | null)[] = closes.map((_, i) => {
    const a = emaFast[i];
    const b = emaSlow[i];
    if (a == null || b == null) return null;
    return a - b;
  });
  // EMA over DIF, skipping leading nulls.
  const deaRaw: (number | null)[] = [];
  {
    const k = 2 / (signal + 1);
    let prev: number | null = null;
    let seen = 0;
    for (let i = 0; i < dif.length; i++) {
      const v = dif[i];
      if (v == null) {
        deaRaw.push(null);
        continue;
      }
      seen += 1;
      if (prev == null) {
        if (seen < signal) {
          deaRaw.push(null);
          continue;
        }
        let sum = 0;
        let n = 0;
        for (let j = i; j >= 0 && n < signal; j--) {
          if (dif[j] != null) {
            sum += dif[j] as number;
            n += 1;
          }
        }
        prev = n === signal ? sum / signal : v;
        deaRaw.push(prev);
        continue;
      }
      prev = v * k + prev * (1 - k);
      deaRaw.push(prev);
    }
  }
  return closes.map((_, i) => {
    const d = dif[i];
    const e = deaRaw[i];
    return {
      dif: d,
      dea: e,
      hist: d != null && e != null ? (d - e) * 2 : null,
    };
  });
}

/** RSI(14) from closes; null until warm-up. */
export function computeRsi(closes: number[], period = 14): (number | null)[] {
  const out: (number | null)[] = closes.map(() => null);
  if (closes.length < period + 1) return out;
  let gain = 0;
  let loss = 0;
  for (let i = 1; i <= period; i++) {
    const d = closes[i] - closes[i - 1];
    if (d >= 0) gain += d;
    else loss -= d;
  }
  let avgGain = gain / period;
  let avgLoss = loss / period;
  out[period] =
    avgLoss === 0 ? 100 : 100 - 100 / (1 + avgGain / avgLoss);
  for (let i = period + 1; i < closes.length; i++) {
    const d = closes[i] - closes[i - 1];
    const g = d > 0 ? d : 0;
    const l = d < 0 ? -d : 0;
    avgGain = (avgGain * (period - 1) + g) / period;
    avgLoss = (avgLoss * (period - 1) + l) / period;
    out[i] =
      avgLoss === 0 ? 100 : 100 - 100 / (1 + avgGain / avgLoss);
  }
  return out;
}
