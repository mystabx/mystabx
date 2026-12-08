/** Frontend instrument stub (code → name / exchange). Replace with master-data API later. */

export type ExchangeId =
  | "DCE"
  | "SHFE"
  | "CZCE"
  | "CFFEX"
  | "INE"
  | "GFEX"
  | "OTHER";

export type InstrumentStub = {
  code: string;
  name: string;
  exchange: ExchangeId;
  /**
   * Curated 主连 (continuous main) contract for this variety.
   * 「主连」tab 只列 `main: true`；玉米可被 health `corn_main` 运行时覆盖。
   * Non-main rows (extra expiries) stay for name lookup / watchlist paste only.
   */
  main?: boolean;
};

export const EXCHANGE_LABELS: Record<ExchangeId, string> = {
  DCE: "大商所 DCE",
  SHFE: "上期所 SHFE",
  CZCE: "郑商所 CZCE",
  CFFEX: "中金所 CFFEX",
  INE: "能源中心 INE",
  GFEX: "广期所 GFEX",
  OTHER: "其他",
};

/** Display order for grouped watchlist. */
export const EXCHANGE_ORDER: ExchangeId[] = [
  "DCE",
  "SHFE",
  "CZCE",
  "CFFEX",
  "INE",
  "GFEX",
  "OTHER",
];

const STUBS: InstrumentStub[] = [
  // DCE — one 主连 per variety; extra months kept for lookup only
  { code: "c2705", name: "玉米2705", exchange: "DCE", main: true },
  { code: "c2709", name: "玉米2709", exchange: "DCE" },
  { code: "m2705", name: "豆粕2705", exchange: "DCE", main: true },
  { code: "m2709", name: "豆粕2709", exchange: "DCE" },
  { code: "i2705", name: "铁矿石2705", exchange: "DCE", main: true },
  { code: "y2705", name: "豆油2705", exchange: "DCE", main: true },
  { code: "p2705", name: "棕榈油2705", exchange: "DCE", main: true },
  // SHFE
  { code: "rb2705", name: "螺纹钢2705", exchange: "SHFE", main: true },
  { code: "rb2709", name: "螺纹钢2709", exchange: "SHFE" },
  { code: "au2706", name: "黄金2706", exchange: "SHFE", main: true },
  { code: "ag2706", name: "白银2706", exchange: "SHFE", main: true },
  { code: "cu2705", name: "铜2705", exchange: "SHFE", main: true },
  { code: "al2705", name: "铝2705", exchange: "SHFE", main: true },
  { code: "ni2705", name: "镍2705", exchange: "SHFE", main: true },
  { code: "ru2705", name: "橡胶2705", exchange: "SHFE", main: true },
  // CZCE
  { code: "SR505", name: "白糖505", exchange: "CZCE", main: true },
  { code: "CF505", name: "棉花505", exchange: "CZCE", main: true },
  { code: "TA505", name: "PTA505", exchange: "CZCE", main: true },
  { code: "MA505", name: "甲醇505", exchange: "CZCE", main: true },
  // CFFEX
  { code: "IF2506", name: "沪深3002506", exchange: "CFFEX", main: true },
  { code: "IH2506", name: "上证502506", exchange: "CFFEX", main: true },
  { code: "IC2506", name: "中证5002506", exchange: "CFFEX", main: true },
  { code: "IM2506", name: "中证10002506", exchange: "CFFEX", main: true },
  // INE / GFEX
  { code: "sc2506", name: "原油2506", exchange: "INE", main: true },
  { code: "lu2506", name: "低硫燃料油2506", exchange: "INE", main: true },
  { code: "si2505", name: "工业硅2505", exchange: "GFEX", main: true },
];

const byCode = new Map(STUBS.map((s) => [s.code.toLowerCase(), s]));

/** Variety prefix → exchange when code is unknown. */
const PREFIX_EXCHANGE: Array<{ re: RegExp; exchange: ExchangeId }> = [
  { re: /^(c|m|y|p|a|b|i|j|jm|l|v|pp|eg|eb|pg|rr|lh|jd|cs)/i, exchange: "DCE" },
  { re: /^(rb|hc|fu|bu|ru|sp|ss|ao|br|ag|au|cu|al|zn|pb|ni|sn)/i, exchange: "SHFE" },
  { re: /^(SR|CF|TA|MA|OI|RM|FG|SA|UR|PF|PK|CJ|AP|SM|SF|ZC|WH|PM|RI|LR|JR|CY)/i, exchange: "CZCE" },
  { re: /^(IF|IH|IC|IM|TS|TF|T|TL)/i, exchange: "CFFEX" },
  { re: /^(sc|lu|nr|bc|ec)/i, exchange: "INE" },
  { re: /^(si|lc|ps)/i, exchange: "GFEX" },
];

export function normalizeInstCode(raw: string): string {
  return String(raw || "").trim();
}

export function lookupInstrument(code: string): InstrumentStub | null {
  const key = normalizeInstCode(code);
  if (!key) return null;
  return byCode.get(key.toLowerCase()) || null;
}

export function resolveExchange(code: string): ExchangeId {
  const stub = lookupInstrument(code);
  if (stub) return stub.exchange;
  const key = normalizeInstCode(code);
  for (const row of PREFIX_EXCHANGE) {
    if (row.re.test(key)) return row.exchange;
  }
  return "OTHER";
}

export function instrumentName(code: string): string {
  const stub = lookupInstrument(code);
  if (stub) return stub.name;
  return normalizeInstCode(code).toUpperCase() || "—";
}

export function searchInstruments(query: string): InstrumentStub[] {
  const q = query.trim().toLowerCase();
  if (!q) return STUBS.slice();
  return STUBS.filter(
    (s) => s.code.toLowerCase().includes(q) || s.name.toLowerCase().includes(q),
  );
}

export function allInstrumentStubs(): InstrumentStub[] {
  return STUBS.slice();
}

function isCornCode(code: string): boolean {
  return /^c\d/i.test(normalizeInstCode(code));
}

/**
 * 主连合约列表 for行情「主连」tab.
 * One primary per variety (`main: true`). Optional `cornMain` from `/api/health`
 * replaces the stub corn row so live 玉米主连 stays authoritative.
 */
export function mainInstrumentStubs(opts?: {
  cornMain?: string;
}): InstrumentStub[] {
  const corn = normalizeInstCode(opts?.cornMain || "");
  const mains = STUBS.filter((s) => s.main);
  if (!corn) return mains.map((s) => ({ ...s }));

  let replaced = false;
  const out: InstrumentStub[] = [];
  for (const s of mains) {
    if (isCornCode(s.code)) {
      if (replaced) continue;
      replaced = true;
      const known = lookupInstrument(corn);
      out.push({
        code: corn,
        name: known?.name || `玉米${corn.replace(/^c/i, "")}`,
        exchange: known?.exchange || "DCE",
        main: true,
      });
      continue;
    }
    out.push({ ...s });
  }
  if (!replaced) {
    const known = lookupInstrument(corn);
    out.unshift({
      code: corn,
      name: known?.name || `玉米${corn.replace(/^c/i, "")}`,
      exchange: known?.exchange || "DCE",
      main: true,
    });
  }
  return out;
}

/** True if code is a curated 主连 (corn uses live `cornMain` when provided). */
export function isMainInstrument(code: string, cornMain?: string): boolean {
  const key = normalizeInstCode(code).toLowerCase();
  if (!key) return false;
  if (cornMain && key === normalizeInstCode(cornMain).toLowerCase()) return true;
  return mainInstrumentStubs({ cornMain }).some(
    (s) => s.code.toLowerCase() === key,
  );
}
