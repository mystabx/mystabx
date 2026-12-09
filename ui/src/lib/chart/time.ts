import type { BusinessDay, UTCTimestamp } from "lightweight-charts";

export const CN_OFFSET_SECONDS = 8 * 3600;

/** Backend returns true UTC seconds; shift once so the chart shows Beijing time. */
export function toChartTime(utcSeconds: number): UTCTimestamp {
  return (utcSeconds + CN_OFFSET_SECONDS) as UTCTimestamp;
}

/** Daily bars: use BusinessDay from UTC calendar parts (no CN offset). */
export function toBusinessDay(utcSeconds: number): BusinessDay {
  const d = new Date(utcSeconds * 1000);
  return {
    year: d.getUTCFullYear(),
    month: d.getUTCMonth() + 1,
    day: d.getUTCDate(),
  };
}

/** Bucket wall-clock ms into period start (for live tail aggregation). */
export function bucketStartMs(tsMs: number, periodMs: number): number {
  return Math.floor(tsMs / periodMs) * periodMs;
}
