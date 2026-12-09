import type { UTCTimestamp } from "lightweight-charts";
import { toBusinessDay, toChartTime } from "./time";
import type { BarData, HistoryBarDto, IntradayPoint } from "./types";

export function mapHistoryToBars(
  rows: HistoryBarDto[],
  period: string,
): BarData[] {
  const daily = period === "1d";
  const out: BarData[] = [];
  let lastTime: string | number | null = null;

  for (const r of rows) {
    if (
      !Number.isFinite(r.o) ||
      !Number.isFinite(r.h) ||
      !Number.isFinite(r.l) ||
      !Number.isFinite(r.c)
    ) {
      continue;
    }
    const time = daily ? toBusinessDay(r.ts) : toChartTime(r.ts);
    const key =
      typeof time === "object"
        ? `${time.year}-${time.month}-${time.day}`
        : time;
    if (key === lastTime) {
      // Strict ascending: keep last duplicate.
      out[out.length - 1] = {
        time,
        open: r.o,
        high: r.h,
        low: r.l,
        close: r.c,
        volume: r.v ?? 0,
      };
      continue;
    }
    lastTime = key;
    out.push({
      time,
      open: r.o,
      high: r.h,
      low: r.l,
      close: r.c,
      volume: r.v ?? 0,
    });
  }
  return out;
}

export function mapHistoryToIntraday(rows: HistoryBarDto[]): IntradayPoint[] {
  const out: IntradayPoint[] = [];
  let lastTs = -Infinity;
  for (const r of rows) {
    if (!(r.c > 0)) continue;
    const time = toChartTime(r.ts);
    if (time <= lastTs) continue;
    lastTs = time;
    out.push({
      time,
      price: r.c,
      avgPrice: r.avg != null && r.avg > 0 ? r.avg : r.c,
      volume: r.v ?? 0,
    });
  }
  return out;
}

/** Live tick → chart time (UTC seconds then +8h once). */
export function liveTickChartTime(tsIsoOrMs?: string | number | null): UTCTimestamp {
  let utcSec: number;
  if (typeof tsIsoOrMs === "number" && Number.isFinite(tsIsoOrMs)) {
    utcSec = tsIsoOrMs > 1e12 ? Math.floor(tsIsoOrMs / 1000) : Math.floor(tsIsoOrMs);
  } else if (typeof tsIsoOrMs === "string" && tsIsoOrMs) {
    const ms = Date.parse(tsIsoOrMs);
    utcSec = Number.isFinite(ms) ? Math.floor(ms / 1000) : Math.floor(Date.now() / 1000);
  } else {
    utcSec = Math.floor(Date.now() / 1000);
  }
  return toChartTime(utcSec);
}
