/** Chart period chips & bucket sizes. */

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
