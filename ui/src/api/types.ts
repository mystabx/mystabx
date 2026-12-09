/** Shared API / feed types. */

export type Health = {
  ok?: boolean;
  service?: string;
  impl?: string;
  version?: string;
  env?: string;
  error?: string;
  md?: {
    mode?: string;
    note?: string;
    corn_main?: string;
    default_inst?: string;
    env_mode?: string;
    trading_env?: string;
  };
};

/** Level-1..5 depth fields are optional; missing levels render as —. */
export type Tick = {
  inst?: string;
  last?: number | null;
  bid1?: number | null;
  ask1?: number | null;
  bid2?: number | null;
  ask2?: number | null;
  bid3?: number | null;
  ask3?: number | null;
  bid4?: number | null;
  ask4?: number | null;
  bid5?: number | null;
  ask5?: number | null;
  bidVol1?: number | null;
  askVol1?: number | null;
  bidVol2?: number | null;
  askVol2?: number | null;
  bidVol3?: number | null;
  askVol3?: number | null;
  bidVol4?: number | null;
  askVol4?: number | null;
  bidVol5?: number | null;
  askVol5?: number | null;
  vol?: number | null;
  /** Open interest when feed provides it. */
  oi?: number | null;
  open?: number | null;
  high?: number | null;
  low?: number | null;
  /** Previous settlement — preferred baseline for 涨跌. */
  preSettle?: number | null;
  preClose?: number | null;
  avg?: number | null;
  turnover?: number | null;
  tradingDay?: string | null;
  limitUp?: number | null;
  limitDown?: number | null;
  settle?: number | null;
  ts?: string;
  source?: string;
  seq?: number;
};

export type DepthLevel = {
  side: "bid" | "ask";
  level: number;
  price: number | null;
  qty: number | null;
};

export type WsEnvelope = {
  type?: string;
  env?: string;
  seq?: number;
  data?: Tick & {
    ok?: boolean;
    mode?: string;
    note?: string;
    corn_main?: string;
    inst?: string | string[];
  };
};
