import type { ISeriesApi, UTCTimestamp } from "lightweight-charts";

export type LiveBar = {
  time: UTCTimestamp;
  open: number;
  high: number;
  low: number;
  close: number;
};

/** Update last bar or append; avoid setData on every tick. */
export function upsertBar(
  series: ISeriesApi<"Candlestick">,
  bar: LiveBar,
): void {
  const data = series.data();
  const last = data[data.length - 1];
  const lastTime =
    last && typeof last.time === "number" ? last.time : -Infinity;

  if (bar.time >= lastTime) {
    series.update(bar);
    return;
  }
  series.update(bar, true);
}
