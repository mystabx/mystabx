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

export type Tick = {
  inst?: string;
  last?: number | null;
  bid1?: number | null;
  ask1?: number | null;
  vol?: number | null;
  ts?: string;
  source?: string;
  seq?: number;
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
