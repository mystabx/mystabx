/** Demo quotes for backend Markets board (§12.6). Not live CTP ticks. */

export type MarketPanelId = "indices" | "fx" | "commodities" | "movers";

export type MarketQuote = {
  id: string;
  symbol: string;
  name: string;
  panel: MarketPanelId;
  last: number;
  chg: number;
  chgPct: number;
  high: number;
  low: number;
  /** Synthetic intraday path for sparkline (normalized 0–1). */
  spark: number[];
  currency?: string;
  exchange?: string;
};

export const MARKET_PANELS: { id: MarketPanelId | "all" | "watchlist"; label: string }[] = [
  { id: "all", label: "全部" },
  { id: "indices", label: "股指" },
  { id: "fx", label: "外汇" },
  { id: "commodities", label: "商品" },
  { id: "movers", label: "涨跌" },
  { id: "watchlist", label: "自选" },
];

function spark(seed: number, n = 24): number[] {
  const out: number[] = [];
  let v = 0.45 + (seed % 7) * 0.04;
  for (let i = 0; i < n; i++) {
    const wobble = Math.sin((seed + i) * 0.55) * 0.06 + Math.cos((seed * 1.7 + i) * 0.31) * 0.04;
    v = Math.min(0.95, Math.max(0.05, v + wobble + ((seed * (i + 3)) % 5) * 0.002 - 0.004));
    out.push(Number(v.toFixed(4)));
  }
  return out;
}

/** Static demo board — domestic futures + FX/index flavor for terminal shell. */
export const DEMO_QUOTES: MarketQuote[] = [
  {
    id: "IF2506",
    symbol: "IF2506",
    name: "沪深300股指",
    panel: "indices",
    last: 3921.2,
    chg: 18.6,
    chgPct: 0.48,
    high: 3938.0,
    low: 3896.4,
    spark: spark(11),
    exchange: "CFFEX",
  },
  {
    id: "IH2506",
    symbol: "IH2506",
    name: "上证50股指",
    panel: "indices",
    last: 2614.8,
    chg: -9.2,
    chgPct: -0.35,
    high: 2631.0,
    low: 2602.6,
    spark: spark(17),
    exchange: "CFFEX",
  },
  {
    id: "IC2506",
    symbol: "IC2506",
    name: "中证500股指",
    panel: "indices",
    last: 5488.4,
    chg: 42.0,
    chgPct: 0.77,
    high: 5512.0,
    low: 5431.2,
    spark: spark(23),
    exchange: "CFFEX",
  },
  {
    id: "IM2506",
    symbol: "IM2506",
    name: "中证1000股指",
    panel: "indices",
    last: 6120.6,
    chg: -28.4,
    chgPct: -0.46,
    high: 6178.0,
    low: 6094.2,
    spark: spark(29),
    exchange: "CFFEX",
  },
  {
    id: "USDCNH",
    symbol: "USDCNH",
    name: "美元兑离岸人民币",
    panel: "fx",
    last: 7.2148,
    chg: -0.0062,
    chgPct: -0.09,
    high: 7.2280,
    low: 7.2095,
    spark: spark(31),
    currency: "CNH",
  },
  {
    id: "EURUSD",
    symbol: "EURUSD",
    name: "欧元兑美元",
    panel: "fx",
    last: 1.0842,
    chg: 0.0018,
    chgPct: 0.17,
    high: 1.0861,
    low: 1.0810,
    spark: spark(37),
    currency: "USD",
  },
  {
    id: "USDJPY",
    symbol: "USDJPY",
    name: "美元兑日元",
    panel: "fx",
    last: 151.24,
    chg: 0.36,
    chgPct: 0.24,
    high: 151.58,
    low: 150.72,
    spark: spark(41),
    currency: "JPY",
  },
  {
    id: "c2705",
    symbol: "c2705",
    name: "玉米主力",
    panel: "commodities",
    last: 2197.0,
    chg: 6.0,
    chgPct: 0.27,
    high: 2204.0,
    low: 2186.0,
    spark: spark(43),
    exchange: "DCE",
  },
  {
    id: "rb2510",
    symbol: "rb2510",
    name: "螺纹钢",
    panel: "commodities",
    last: 3182.0,
    chg: -24.0,
    chgPct: -0.75,
    high: 3216.0,
    low: 3174.0,
    spark: spark(47),
    exchange: "SHFE",
  },
  {
    id: "au2512",
    symbol: "au2512",
    name: "黄金",
    panel: "commodities",
    last: 612.48,
    chg: 3.16,
    chgPct: 0.52,
    high: 614.20,
    low: 608.10,
    spark: spark(53),
    exchange: "SHFE",
  },
  {
    id: "sc2507",
    symbol: "sc2507",
    name: "原油",
    panel: "commodities",
    last: 548.9,
    chg: -4.7,
    chgPct: -0.85,
    high: 556.2,
    low: 545.1,
    spark: spark(59),
    exchange: "INE",
  },
  {
    id: "m2509",
    symbol: "m2509",
    name: "豆粕",
    panel: "commodities",
    last: 2863.0,
    chg: 31.0,
    chgPct: 1.09,
    high: 2878.0,
    low: 2821.0,
    spark: spark(61),
    exchange: "DCE",
  },
  {
    id: "ag2512",
    symbol: "ag2512",
    name: "白银",
    panel: "movers",
    last: 7612.0,
    chg: 148.0,
    chgPct: 1.98,
    high: 7650.0,
    low: 7420.0,
    spark: spark(67),
    exchange: "SHFE",
  },
  {
    id: "i2509",
    symbol: "i2509",
    name: "铁矿石",
    panel: "movers",
    last: 748.5,
    chg: -18.5,
    chgPct: -2.41,
    high: 772.0,
    low: 746.0,
    spark: spark(71),
    exchange: "DCE",
  },
  {
    id: "TA509",
    symbol: "TA509",
    name: "PTA",
    panel: "movers",
    last: 5216.0,
    chg: 86.0,
    chgPct: 1.68,
    high: 5248.0,
    low: 5110.0,
    spark: spark(73),
    exchange: "CZCE",
  },
  {
    id: "FG509",
    symbol: "FG509",
    name: "玻璃",
    panel: "movers",
    last: 1188.0,
    chg: -22.0,
    chgPct: -1.82,
    high: 1216.0,
    low: 1182.0,
    spark: spark(79),
    exchange: "CZCE",
  },
];

export const PANEL_TITLES: Record<MarketPanelId, string> = {
  indices: "股指",
  fx: "外汇",
  commodities: "商品",
  movers: "涨跌榜",
};

export function formatPrice(n: number, symbol: string): string {
  if (symbol.includes("USD") || symbol === "USDCNH" || symbol === "EURUSD") {
    return n.toFixed(symbol === "USDJPY" ? 2 : 4);
  }
  if (Number.isInteger(n) || Math.abs(n) >= 100) return n.toFixed(1);
  return n.toFixed(2);
}

export function formatSigned(n: number, digits = 2): string {
  const abs = Math.abs(n).toFixed(digits);
  if (n > 0) return `+${abs}`;
  if (n < 0) return `-${abs}`;
  return abs;
}
