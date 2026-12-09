/** Tick → OHLC bar aggregation + indicators (MACD / RSI). No synthetic seed bars. */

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

/** 全量周期芯片（分时 + K）；自选上下图共用，仅默认选中不同。 */
export const TIMEFRAMES: { id: TimeframeId; label: string; ms: number }[] = [
  { id: "tick", label: "分时", ms: 5_000 },
  { id: "1m", label: "1分", ms: 60_000 },
  { id: "5m", label: "5分", ms: 5 * 60_000 },
  { id: "15m", label: "15分", ms: 15 * 60_000 },
  { id: "30m", label: "30分", ms: 30 * 60_000 },
  { id: "1h", label: "1时", ms: 60 * 60_000 },
  { id: "1d", label: "日K", ms: 24 * 60 * 60_000 },
];

/** @deprecated 与 TIMEFRAMES 相同；保留别名以免外部引用断裂。 */
export const K_TIMEFRAMES = TIMEFRAMES;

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

/** Aggregate chronological price points into OHLC bars (live tail; maxBars=0 keeps all). */
export function aggregateBars(
  points: PricePoint[],
  bucketMs: number,
  maxBars = 0,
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
  if (maxBars > 0 && bars.length > maxBars) return bars.slice(-maxBars);
  return bars;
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
