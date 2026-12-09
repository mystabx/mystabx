/**
 * Dev-only: serve GET /api/md/history before the Vite proxy
 * (C++ server_api does not yet expose this route).
 *
 * Preferred: spawn Python `md.history_cli` (Hive Parquet + SQLite/CSV fallback).
 * Fallback: in-process SQLite + CSV (same contract) when Python is unavailable.
 * Contract: docs/guides/lightweight-charts.md §5 · docs/guides/history-data-read.md.
 */
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import type { IncomingMessage, ServerResponse } from "node:http";
import path from "node:path";
import { DatabaseSync } from "node:sqlite";
import type { Plugin } from "vite";

const DEFAULT_LIMIT = 20000;
const MAX_LIMIT = 50000;
const CN_OFFSET = 8 * 3600;

const PERIOD_ALIAS: Record<string, string> = {
  tick: "tick",
  "1m": "1m",
  "5m": "5m",
  "15m": "15m",
  "30m": "30m",
  "1h": "1h",
  "60m": "1h",
  "1d": "1d",
  d: "1d",
  day: "1d",
};

const AGG_MINUTES: Record<string, number> = {
  "5m": 5,
  "15m": 15,
  "30m": 30,
  "1h": 60,
};

type BarRow = {
  trade_date: string;
  minute: string;
  o: number;
  h: number;
  l: number;
  c: number;
  v: number;
};

type ApiBar = {
  ts: number;
  o: number;
  h: number;
  l: number;
  c: number;
  v: number;
  avg?: number;
};

function sendJson(res: ServerResponse, code: number, body: unknown) {
  const data = Buffer.from(JSON.stringify(body), "utf8");
  res.statusCode = code;
  res.setHeader("Content-Type", "application/json; charset=utf-8");
  res.setHeader("Cache-Control", "no-store");
  res.setHeader("Content-Length", String(data.length));
  res.end(data);
}

function normalizeSymbol(raw: string): string {
  return String(raw || "").trim().toUpperCase();
}

function symbolCandidates(symbol: string): string[] {
  const sym = normalizeSymbol(symbol);
  if (!sym) return [];
  return [...new Set([sym, sym.toLowerCase(), sym.toUpperCase()])];
}

function clampLimit(raw: string | null): number {
  const n = raw != null ? Number.parseInt(raw, 10) : DEFAULT_LIMIT;
  if (!Number.isFinite(n)) return DEFAULT_LIMIT;
  return Math.max(1, Math.min(n, MAX_LIMIT));
}

function parseDay(s: string | null): string | null {
  if (!s) return null;
  const m = /^(\d{4}-\d{2}-\d{2})/.exec(s);
  return m ? m[1] : null;
}

/** trade_date + HH:MM as Asia/Shanghai → true UTC seconds. */
function cnToUtcSeconds(tradeDate: string, minute: string): number {
  let hm = minute.trim();
  if (/^\d:\d{2}$/.test(hm)) hm = `0${hm}`;
  const [y, mo, d] = tradeDate.split("-").map(Number);
  const parts = hm.split(":").map((x) => Number(x));
  const hh = parts[0] || 0;
  const mm = parts[1] || 0;
  const ss = parts[2] || 0;
  // Components are CN wall time; Date.UTC treats them as UTC → subtract offset.
  return Math.floor(Date.UTC(y, mo - 1, d, hh, mm, ss) / 1000) - CN_OFFSET;
}

function dbPaths(repoRoot: string): string[] {
  const dir = path.join(repoRoot, "data", "history_db");
  return ["simnow.db", "hongyuan.db"]
    .map((n) => path.join(dir, n))
    .filter((p) => fs.existsSync(p));
}

function queryBars(
  repoRoot: string,
  periodSql: string,
  symbol: string,
  fromD: string | null,
  toD: string | null,
  limit: number,
): BarRow[] {
  const candidates = symbolCandidates(symbol);
  if (!candidates.length) return [];
  const placeholders = candidates.map(() => "?").join(",");
  let sql =
    `SELECT instrument, trade_date, minute, open, high, low, close, volume ` +
    `FROM md_bars WHERE instrument IN (${placeholders}) AND period = ? `;
  const params: (string | number)[] = [...candidates, periodSql];
  if (fromD) {
    sql += "AND trade_date >= ? ";
    params.push(fromD);
  }
  if (toD) {
    sql += "AND trade_date <= ? ";
    params.push(toD);
  }
  sql += "ORDER BY trade_date ASC, minute ASC";

  const merged = new Map<string, BarRow>();
  for (const dbPath of dbPaths(repoRoot)) {
    let db: DatabaseSync | null = null;
    try {
      db = new DatabaseSync(dbPath, { readOnly: true });
      const stmt = db.prepare(sql);
      const rows = stmt.all(...params) as Record<string, unknown>[];
      for (const row of rows) {
        const td = String(row.trade_date);
        const minute = String(row.minute);
        const key = `${td}|${minute}`;
        if (merged.has(key)) continue;
        merged.set(key, {
          trade_date: td,
          minute,
          o: Number(row.open),
          h: Number(row.high),
          l: Number(row.low),
          c: Number(row.close),
          v: Number(row.volume) || 0,
        });
      }
    } catch {
      /* skip bad db */
    } finally {
      try {
        db?.close();
      } catch {
        /* ignore */
      }
    }
    if (merged.size >= limit) break;
  }

  const bars = [...merged.values()].sort((a, b) =>
    a.trade_date === b.trade_date
      ? a.minute.localeCompare(b.minute)
      : a.trade_date.localeCompare(b.trade_date),
  );
  return bars.length > limit ? bars.slice(-limit) : bars;
}

function toApiBars(rows: BarRow[], daily: boolean): ApiBar[] {
  return rows.map((r) => {
    let ts: number;
    if (daily) {
      const [y, m, d] = r.trade_date.split("-").map(Number);
      ts = Math.floor(Date.UTC(y, m - 1, d) / 1000);
    } else {
      ts = cnToUtcSeconds(r.trade_date, r.minute);
    }
    return { ts, o: r.o, h: r.h, l: r.l, c: r.c, v: r.v };
  });
}

function aggregate(rows: BarRow[], minutes: number): ApiBar[] {
  const buckets = new Map<number, ApiBar>();
  for (const r of rows) {
    const ts = cnToUtcSeconds(r.trade_date, r.minute);
    const bucket = Math.floor(ts / (minutes * 60)) * (minutes * 60);
    const cur = buckets.get(bucket);
    if (!cur) {
      buckets.set(bucket, { ts: bucket, o: r.o, h: r.h, l: r.l, c: r.c, v: r.v });
    } else {
      cur.h = Math.max(cur.h, r.h);
      cur.l = Math.min(cur.l, r.l);
      cur.c = r.c;
      cur.v += r.v;
    }
  }
  return [...buckets.keys()]
    .sort((a, b) => a - b)
    .map((k) => buckets.get(k)!);
}

function tickDirs(repoRoot: string, symbol: string): string[] {
  const sym = normalizeSymbol(symbol);
  const base = path.join(repoRoot, "data", "ticks");
  const names = [...new Set([sym.toLowerCase(), sym.toUpperCase(), sym])];
  return names
    .map((n) => path.join(base, n))
    .filter((p) => fs.existsSync(p) && fs.statSync(p).isDirectory());
}

function loadTicks(
  repoRoot: string,
  symbol: string,
  fromD: string | null,
  toD: string | null,
  limit: number,
): ApiBar[] {
  const dirs = tickDirs(repoRoot, symbol);
  if (!dirs.length) return [];

  let files: string[] = [];
  for (const dir of dirs) {
    for (const name of fs.readdirSync(dir).sort()) {
      if (!name.endsWith(".csv")) continue;
      const day = parseDay(name);
      if (!day) continue;
      if (fromD && day < fromD) continue;
      if (toD && day > toD) continue;
      files.push(path.join(dir, name));
    }
  }
  if (!files.length) {
    for (const dir of dirs) {
      const csvs = fs
        .readdirSync(dir)
        .filter((f) => f.endsWith(".csv"))
        .sort();
      if (csvs.length) {
        files = [path.join(dir, csvs[csvs.length - 1])];
        break;
      }
    }
  }

  const points: ApiBar[] = [];
  let prevVol: number | null = null;
  for (const file of files) {
    let text: string;
    try {
      text = fs.readFileSync(file, "utf8");
    } catch {
      continue;
    }
    const lines = text.split(/\r?\n/);
    if (lines.length < 2) continue;
    const header = lines[0].split(",");
    const idx = (k: string) => header.indexOf(k);
    const iDt = idx("datetime");
    const iLast = idx("last_price");
    const iVol = idx("volume");
    if (iDt < 0 || iLast < 0) continue;

    for (let i = 1; i < lines.length; i++) {
      const line = lines[i].trim();
      if (!line) continue;
      const cols = line.split(",");
      const rawDt = cols[iDt]?.trim() || "";
      const last = Number(cols[iLast]);
      if (!(last > 0)) continue;
      const m = /^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2}):(\d{2})/.exec(rawDt);
      if (!m) continue;
      const [, ys, mos, ds, hs, mis, ss] = m;
      const ts =
        Math.floor(
          Date.UTC(+ys, +mos - 1, +ds, +hs, +mis, +ss) / 1000,
        ) - CN_OFFSET;
      const vol = iVol >= 0 ? Number(cols[iVol]) || 0 : 0;
      let delta = 0;
      if (prevVol != null && vol >= prevVol) delta = vol - prevVol;
      else if (prevVol != null && vol < prevVol) delta = vol;
      prevVol = vol;
      points.push({ ts, o: last, h: last, l: last, c: last, v: delta });
    }
  }

  let sumPv = 0;
  let sumV = 0;
  for (const p of points) {
    const dv = Math.max(0, p.v);
    if (dv > 0) {
      sumPv += p.c * dv;
      sumV += dv;
    }
    p.avg = sumV > 0 ? sumPv / sumV : p.c;
  }

  return points.length > limit ? points.slice(-limit) : points;
}

function historyPayload(
  repoRoot: string,
  qs: URLSearchParams,
): Record<string, unknown> {
  const symbol = normalizeSymbol(qs.get("symbol") || qs.get("inst") || "");
  const periodRaw = (qs.get("period") || "1m").trim().toLowerCase();
  const period = PERIOD_ALIAS[periodRaw];
  const limit = clampLimit(qs.get("limit"));
  const fromD = parseDay(qs.get("from"));
  const toD = parseDay(qs.get("to"));

  if (!symbol) {
    return { ok: false, error: "missing_symbol", bars: [], next: null };
  }
  if (!period) {
    return { ok: false, error: "bad_period", period: periodRaw, bars: [], next: null };
  }

  if (period === "tick") {
    const bars = loadTicks(repoRoot, symbol, fromD, toD, limit);
    return {
      ok: true,
      symbol,
      period,
      source: "ticks_csv",
      bars,
      next: null,
    };
  }

  if (period === "1d") {
    let rows = queryBars(repoRoot, "1d", symbol, fromD, toD, limit);
    if (rows.length < 2) {
      const m1 = queryBars(
        repoRoot,
        "1m",
        symbol,
        fromD,
        toD,
        Math.min(limit * 400, MAX_LIMIT),
      );
      const byDay = new Map<string, BarRow>();
      for (const r of m1) {
        const cur = byDay.get(r.trade_date);
        if (!cur) {
          byDay.set(r.trade_date, {
            trade_date: r.trade_date,
            minute: "15:00",
            o: r.o,
            h: r.h,
            l: r.l,
            c: r.c,
            v: r.v,
          });
        } else {
          cur.h = Math.max(cur.h, r.h);
          cur.l = Math.min(cur.l, r.l);
          cur.c = r.c;
          cur.v += r.v;
        }
      }
      rows = [...byDay.keys()]
        .sort()
        .map((k) => byDay.get(k)!);
      if (rows.length > limit) rows = rows.slice(-limit);
    }
    return {
      ok: true,
      symbol,
      period,
      source: "history_db",
      bars: toApiBars(rows, true),
      next: null,
    };
  }

  if (period === "1m") {
    const rows = queryBars(repoRoot, "1m", symbol, fromD, toD, limit);
    return {
      ok: true,
      symbol,
      period,
      source: "history_db",
      bars: toApiBars(rows, false),
      next: null,
    };
  }

  const minutes = AGG_MINUTES[period];
  const rawLimit = Math.min(limit * minutes, MAX_LIMIT);
  const rows = queryBars(repoRoot, "1m", symbol, fromD, toD, rawLimit);
  let bars = aggregate(rows, minutes);
  if (bars.length > limit) bars = bars.slice(-limit);
  return {
    ok: true,
    symbol,
    period,
    source: "history_db",
    bars,
    next: null,
  };
}

function pythonCandidates(): string[] {
  const list: string[] = [];
  const push = (bin?: string) => {
    if (bin && !list.includes(bin)) list.push(bin);
  };
  push(process.env.MYSTABX_PYTHON);
  push("python3");
  push("/usr/bin/python3");
  push("/opt/homebrew/bin/python3");
  return list;
}

let historyPython: string | undefined;

/** Prefer an interpreter that can import pyarrow (Hive Parquet). */
function resolveHistoryPython(): string {
  if (historyPython) return historyPython;
  for (const bin of pythonCandidates()) {
    const probe = spawnSync(bin, ["-c", "import pyarrow"], {
      encoding: "utf8",
      timeout: 20_000,
    });
    if (probe.status === 0) {
      historyPython = bin;
      return bin;
    }
  }
  historyPython = process.env.MYSTABX_PYTHON || "python3";
  return historyPython;
}

function historyViaPython(
  repoRoot: string,
  params: URLSearchParams,
): Record<string, unknown> | null {
  const apiDir = path.join(repoRoot, "api");
  const args = [
    "-m",
    "md.history_cli",
    `symbol=${params.get("symbol") || params.get("inst") || ""}`,
    `period=${params.get("period") || "1m"}`,
  ];
  for (const key of ["from", "to", "limit", "kind", "exchange"] as const) {
    const v = params.get(key);
    if (v) args.push(`${key}=${v}`);
  }
  const r = spawnSync(resolveHistoryPython(), args, {
    cwd: apiDir,
    encoding: "utf8",
    env: { ...process.env, PYTHONPATH: apiDir },
    maxBuffer: 64 * 1024 * 1024,
    timeout: 60_000,
  });
  if (r.error || r.status === null) return null;
  const text = (r.stdout || "").trim();
  if (!text) return null;
  try {
    const line = text.includes("\n") ? text.split("\n").filter(Boolean).pop()! : text;
    return JSON.parse(line) as Record<string, unknown>;
  } catch {
    return null;
  }
}

export function mystabxMdHistoryMiddleware(repoRoot: string): Plugin {
  return {
    name: "mystabx-md-history-middleware",
    configureServer(server) {
      server.middlewares.use((req: IncomingMessage, res: ServerResponse, next) => {
        const url = req.url || "";
        if (!url.startsWith("/api/md/history")) return next();
        if (req.method !== "GET" && req.method !== "HEAD") return next();

        try {
          const u = new URL(url, "http://127.0.0.1");
          const viaPy = historyViaPython(repoRoot, u.searchParams);
          const body = viaPy ?? historyPayload(repoRoot, u.searchParams);
          sendJson(res, body.ok === false ? 400 : 200, body);
        } catch (err) {
          sendJson(res, 500, {
            ok: false,
            error: "history_failed",
            message: err instanceof Error ? err.message : String(err),
            bars: [],
            next: null,
          });
        }
      });
    },
  };
}
