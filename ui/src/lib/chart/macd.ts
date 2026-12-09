import type { BusinessDay, UTCTimestamp } from "lightweight-charts";
import type { BarData } from "./types";
import { computeMacd } from "../../components/markets/chartBars";

export type MacdSeriesPoint = {
  time: UTCTimestamp | BusinessDay;
  dif: number | null;
  dea: number | null;
  hist: number | null;
};

export function macdFromBars(bars: BarData[]): MacdSeriesPoint[] {
  const closes = bars.map((b) => b.close);
  const pts = computeMacd(closes);
  return bars.map((b, i) => ({
    time: b.time,
    dif: pts[i]?.dif ?? null,
    dea: pts[i]?.dea ?? null,
    hist: pts[i]?.hist ?? null,
  }));
}
