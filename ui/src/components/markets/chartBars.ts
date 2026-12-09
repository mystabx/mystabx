/**
 * Markets chart helpers: period defs + live tick→OHLC aggregation.
 * Indicator math lives in `lib/chart/indicators`; prefer importing from `lib/chart`.
 */

export type {
  TimeframeId,
  IndicatorId,
} from "../../lib/chart/timeframes";
export {
  TIMEFRAMES,
  K_TIMEFRAMES,
  INDICATORS,
  timeframeMs,
  isTimeframeId,
  isIndicatorId,
} from "../../lib/chart/timeframes";

export type {
  MacdPoint,
} from "../../lib/chart/indicators";
export {
  sma,
  ema,
  computeMacd,
  computeRsi,
} from "../../lib/chart/indicators";

export type OhlcBar = {
  t: number;
  o: number;
  h: number;
  l: number;
  c: number;
  v: number;
};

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
