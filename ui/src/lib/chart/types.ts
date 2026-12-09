import type { BusinessDay, UTCTimestamp } from "lightweight-charts";

/** Unified OHLC bar for chart series; daily uses BusinessDay. */
export type BarData = {
  time: UTCTimestamp | BusinessDay;
  open: number;
  high: number;
  low: number;
  close: number;
  volume: number;
};

/** Intraday point: last + session VWAP. */
export type IntradayPoint = {
  time: UTCTimestamp;
  price: number;
  avgPrice: number;
  volume: number;
};

/** Wire format from GET /api/md/history. */
export type HistoryBarDto = {
  ts: number;
  o: number;
  h: number;
  l: number;
  c: number;
  v: number;
  avg?: number;
};

export type HistoryResponse = {
  ok?: boolean;
  symbol: string;
  period: string;
  source: string;
  bars: HistoryBarDto[];
  next: string | null;
  error?: string;
};
