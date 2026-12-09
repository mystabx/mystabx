"""GET /api/md/history — bars from Hive Parquet + SQLite/CSV fallback.

Preferred path: partition-pruned `data/history/` Parquet (see
`docs/guides/history-data-read.md`). Fallback: `data/history_db` SQLite +
`data/ticks` CSV. Aligns with docs/guides/lightweight-charts.md §5.
"""

from __future__ import annotations

import csv
import sqlite3
from datetime import date, datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Optional

from md.parquet_history import read_bars_parquet, read_ticks_parquet

CN = timezone(timedelta(hours=8))
ROOT = Path(__file__).resolve().parents[2]
HISTORY_DB = ROOT / "data" / "history_db"
TICKS_DIR = ROOT / "data" / "ticks"
META_DIR = ROOT / "data" / "meta"

PERIOD_ALIAS = {
    "tick": "tick",
    "1m": "1m",
    "5m": "5m",
    "15m": "15m",
    "30m": "30m",
    "1h": "1h",
    "60m": "1h",
    "1d": "1d",
    "d": "1d",
    "day": "1d",
}

# Minutes per aggregated bar (from 1m base).
AGG_MINUTES = {"5m": 5, "15m": 15, "30m": 30, "1h": 60}

DEFAULT_LIMIT = 20000
MAX_LIMIT = 50000


def _repo_root() -> Path:
    return ROOT


def normalize_symbol(raw: str) -> str:
    s = (raw or "").strip()
    if not s:
        return ""
    # Frontend often sends lowercase without exchange suffix.
    return s.upper()


def _symbol_candidates(symbol: str) -> list[str]:
    """Match SQLite instrument casing variants (rb2701 / RB2701)."""
    sym = normalize_symbol(symbol)
    if not sym:
        return []
    out = [sym, sym.lower(), sym.upper()]
    # Dedup preserve order
    seen: set[str] = set()
    uniq: list[str] = []
    for x in out:
        if x not in seen:
            seen.add(x)
            uniq.append(x)
    return uniq


def _db_paths() -> list[Path]:
    paths: list[Path] = []
    for name in ("simnow.db", "hongyuan.db"):
        p = HISTORY_DB / name
        if p.is_file():
            paths.append(p)
    return paths


def _cn_to_utc_seconds(trade_date: str, minute: str) -> int:
    """trade_date YYYY-MM-DD + minute HH:MM as Asia/Shanghai → true UTC seconds."""
    hm = minute.strip()
    if len(hm) == 4 and hm[1] == ":":  # H:MM
        hm = f"0{hm}"
    if len(hm) == 5:
        dt = datetime.strptime(f"{trade_date} {hm}", "%Y-%m-%d %H:%M").replace(
            tzinfo=CN
        )
    else:
        dt = datetime.strptime(f"{trade_date} {hm}", "%Y-%m-%d %H:%M:%S").replace(
            tzinfo=CN
        )
    return int(dt.timestamp())


def _parse_day(s: Optional[str]) -> Optional[date]:
    if not s:
        return None
    try:
        return date.fromisoformat(s[:10])
    except ValueError:
        return None


def _clamp_limit(raw: Optional[str]) -> int:
    try:
        n = int(raw) if raw is not None else DEFAULT_LIMIT
    except ValueError:
        n = DEFAULT_LIMIT
    return max(1, min(n, MAX_LIMIT))


def _query_bars(
    period_sql: str,
    symbol: str,
    from_d: Optional[date],
    to_d: Optional[date],
    limit: int,
) -> list[dict[str, Any]]:
    candidates = _symbol_candidates(symbol)
    if not candidates:
        return []
    placeholders = ",".join("?" for _ in candidates)
    sql = (
        f"SELECT instrument, trade_date, minute, open, high, low, close, volume "
        f"FROM md_bars WHERE instrument IN ({placeholders}) AND period = ? "
    )
    params: list[Any] = [*candidates, period_sql]
    if from_d:
        sql += "AND trade_date >= ? "
        params.append(from_d.isoformat())
    if to_d:
        sql += "AND trade_date <= ? "
        params.append(to_d.isoformat())
    sql += "ORDER BY trade_date ASC, minute ASC"

    # Merge DBs; prefer first non-empty (simnow usually fuller).
    merged: dict[tuple[str, str], dict[str, Any]] = {}
    for db in _db_paths():
        try:
            con = sqlite3.connect(f"file:{db}?mode=ro", uri=True)
        except sqlite3.Error:
            continue
        try:
            rows = con.execute(sql, params).fetchall()
        except sqlite3.Error:
            con.close()
            continue
        con.close()
        for inst, td, minute, o, h, l, c, v in rows:
            key = (str(td), str(minute))
            if key in merged:
                continue
            merged[key] = {
                "trade_date": str(td),
                "minute": str(minute),
                "o": float(o),
                "h": float(h),
                "l": float(l),
                "c": float(c),
                "v": int(v or 0),
            }
        if len(merged) >= limit:
            break

    bars = sorted(merged.values(), key=lambda b: (b["trade_date"], b["minute"]))
    if len(bars) > limit:
        bars = bars[-limit:]
    return bars


def _to_api_bars(rows: list[dict[str, Any]], daily: bool) -> list[dict[str, Any]]:
    out: list[dict[str, Any]] = []
    for r in rows:
        if daily:
            # UTC midnight of calendar trade date (FE → BusinessDay via UTC parts).
            y, m, d = (int(x) for x in r["trade_date"].split("-"))
            ts = int(datetime(y, m, d, tzinfo=timezone.utc).timestamp())
        else:
            ts = _cn_to_utc_seconds(r["trade_date"], r["minute"])
        out.append(
            {
                "ts": ts,
                "o": r["o"],
                "h": r["h"],
                "l": r["l"],
                "c": r["c"],
                "v": r["v"],
            }
        )
    return out


def _aggregate(rows: list[dict[str, Any]], minutes: int) -> list[dict[str, Any]]:
    """Bucket 1m rows into N-minute bars (period start)."""
    buckets: dict[int, dict[str, Any]] = {}
    for r in rows:
        ts = _cn_to_utc_seconds(r["trade_date"], r["minute"])
        bucket = (ts // (minutes * 60)) * (minutes * 60)
        cur = buckets.get(bucket)
        if cur is None:
            buckets[bucket] = {
                "ts": bucket,
                "o": r["o"],
                "h": r["h"],
                "l": r["l"],
                "c": r["c"],
                "v": r["v"],
            }
        else:
            cur["h"] = max(cur["h"], r["h"])
            cur["l"] = min(cur["l"], r["l"])
            cur["c"] = r["c"]
            cur["v"] += r["v"]
    return [buckets[k] for k in sorted(buckets)]


def _tick_dirs(symbol: str) -> list[Path]:
    sym = normalize_symbol(symbol)
    if not sym:
        return []
    dirs: list[Path] = []
    for name in (sym.lower(), sym.upper(), sym):
        p = TICKS_DIR / name
        if p.is_dir() and p not in dirs:
            dirs.append(p)
    return dirs


def _load_ticks(
    symbol: str,
    from_d: Optional[date],
    to_d: Optional[date],
    limit: int,
) -> list[dict[str, Any]]:
    """Return OHLC-like 1s/tick samples as bars (o=h=l=c=last, v=delta volume)."""
    dirs = _tick_dirs(symbol)
    if not dirs:
        return []
    files: list[Path] = []
    for d in dirs:
        for f in sorted(d.glob("*.csv")):
            day = _parse_day(f.stem)
            if day is None:
                continue
            if from_d and day < from_d:
                continue
            if to_d and day > to_d:
                continue
            files.append(f)
    if not files:
        # Latest day if no range
        for d in dirs:
            cands = sorted(d.glob("*.csv"))
            if cands:
                files = [cands[-1]]
                break

    points: list[dict[str, Any]] = []
    prev_vol: Optional[int] = None
    for path in files:
        try:
            with path.open("r", encoding="utf-8", newline="") as fh:
                reader = csv.DictReader(fh)
                for row in reader:
                    raw_dt = (row.get("datetime") or "").strip()
                    last_s = row.get("last_price") or ""
                    try:
                        last = float(last_s)
                    except ValueError:
                        continue
                    if not (last > 0):
                        continue
                    try:
                        dt = datetime.strptime(raw_dt, "%Y-%m-%d %H:%M:%S").replace(
                            tzinfo=CN
                        )
                    except ValueError:
                        try:
                            dt = datetime.strptime(
                                raw_dt, "%Y-%m-%d %H:%M:%S.%f"
                            ).replace(tzinfo=CN)
                        except ValueError:
                            continue
                    ts = int(dt.timestamp())
                    try:
                        vol = int(float(row.get("volume") or 0))
                    except ValueError:
                        vol = 0
                    delta = 0
                    if prev_vol is not None and vol >= prev_vol:
                        delta = vol - prev_vol
                    elif prev_vol is not None and vol < prev_vol:
                        delta = vol  # session reset
                    prev_vol = vol
                    points.append(
                        {
                            "ts": ts,
                            "o": last,
                            "h": last,
                            "l": last,
                            "c": last,
                            "v": delta,
                            "avg": last,  # overwritten below for VWAP path
                        }
                    )
        except OSError:
            continue

    # VWAP cumulative for intraday consumers (optional field).
    sum_pv = 0.0
    sum_v = 0
    for p in points:
        dv = max(0, int(p["v"]))
        if dv > 0:
            sum_pv += p["c"] * dv
            sum_v += dv
        p["avg"] = (sum_pv / sum_v) if sum_v > 0 else p["c"]

    if len(points) > limit:
        points = points[-limit:]
    return points


def history_payload(
    symbol: str,
    period: str,
    from_s: Optional[str] = None,
    to_s: Optional[str] = None,
    limit_s: Optional[str] = None,
    kind: Optional[str] = None,
    exchange: Optional[str] = None,
) -> dict[str, Any]:
    sym = normalize_symbol(symbol)
    # Keep continuous Chinese names intact (normalize_symbol uppercases ASCII only path).
    raw_sym = (symbol or "").strip()
    if "主力连续" in raw_sym:
        sym = raw_sym
    per = PERIOD_ALIAS.get((period or "1m").strip().lower(), None)
    if not sym:
        return {"ok": False, "error": "missing_symbol", "bars": [], "next": None}
    if per is None:
        return {
            "ok": False,
            "error": "bad_period",
            "period": period,
            "bars": [],
            "next": None,
        }

    limit = _clamp_limit(limit_s)
    from_d = _parse_day(from_s)
    to_d = _parse_day(to_s)
    kind_s = (kind or "auto").strip().lower() or "auto"
    exchange_s = (exchange or "").strip() or None

    def _ok(
        bars: list[dict[str, Any]], source: str, extra: Optional[dict[str, Any]] = None
    ) -> dict[str, Any]:
        body: dict[str, Any] = {
            "ok": True,
            "symbol": sym,
            "period": per,
            "source": source,
            "bars": bars,
            "next": None,
        }
        if kind_s != "auto":
            body["kind"] = kind_s
        if exchange_s:
            body["exchange"] = exchange_s
        if extra:
            body.update(extra)
        return body

    if per == "tick":
        pq_bars, pq_src = read_ticks_parquet(
            sym, from_d, to_d, limit, kind=kind_s, exchange=exchange_s
        )
        if pq_bars:
            return _ok(pq_bars, pq_src)
        rows = _load_ticks(sym, from_d, to_d, limit)
        bars = [
            {
                "ts": r["ts"],
                "o": r["o"],
                "h": r["h"],
                "l": r["l"],
                "c": r["c"],
                "v": r["v"],
                "avg": r.get("avg", r["c"]),
            }
            for r in rows
        ]
        return _ok(bars, "ticks_csv" if bars else "none", {"fallback_from": pq_src})

    if per == "1d":
        pq_bars, pq_src = read_bars_parquet(
            sym,
            "daily",
            from_d,
            to_d,
            limit,
            kind=kind_s,
            exchange=exchange_s,
            daily=True,
        )
        if len(pq_bars) >= 2:
            return _ok(pq_bars, pq_src)
        if pq_bars:
            return _ok(pq_bars, pq_src)
        rows = _query_bars("1d", sym, from_d, to_d, limit)
        if len(rows) >= 2:
            return _ok(_to_api_bars(rows, daily=True), "history_db", {"fallback_from": pq_src})
        # Prefer synthesizing from parquet 1m, then SQLite 1m.
        m1_pq, _m1_src = read_bars_parquet(
            sym,
            "minute1",
            from_d,
            to_d,
            min(limit * 400, MAX_LIMIT),
            kind=kind_s,
            exchange=exchange_s,
            daily=False,
        )
        if m1_pq:
            by_day: dict[str, dict[str, Any]] = {}
            for b in m1_pq:
                day = datetime.fromtimestamp(b["ts"], tz=CN).date().isoformat()
                cur = by_day.get(day)
                if cur is None:
                    y, m, d = (int(x) for x in day.split("-"))
                    by_day[day] = {
                        "ts": int(datetime(y, m, d, tzinfo=timezone.utc).timestamp()),
                        "o": b["o"],
                        "h": b["h"],
                        "l": b["l"],
                        "c": b["c"],
                        "v": b["v"],
                    }
                else:
                    cur["h"] = max(cur["h"], b["h"])
                    cur["l"] = min(cur["l"], b["l"])
                    cur["c"] = b["c"]
                    cur["v"] += b["v"]
            bars = [by_day[k] for k in sorted(by_day)]
            if len(bars) > limit:
                bars = bars[-limit:]
            return _ok(bars, "history_parquet", {"derived_from": "minute1"})
        m1 = _query_bars("1m", sym, from_d, to_d, min(limit * 400, MAX_LIMIT))
        by_day_sql: dict[str, dict[str, Any]] = {}
        for r in m1:
            td = r["trade_date"]
            cur = by_day_sql.get(td)
            if cur is None:
                by_day_sql[td] = {
                    "trade_date": td,
                    "minute": "15:00",
                    "o": r["o"],
                    "h": r["h"],
                    "l": r["l"],
                    "c": r["c"],
                    "v": r["v"],
                }
            else:
                cur["h"] = max(cur["h"], r["h"])
                cur["l"] = min(cur["l"], r["l"])
                cur["c"] = r["c"]
                cur["v"] += r["v"]
        rows = [by_day_sql[k] for k in sorted(by_day_sql)]
        if len(rows) > limit:
            rows = rows[-limit:]
        bars = _to_api_bars(rows, daily=True)
        return _ok(bars, "history_db" if bars else "none", {"fallback_from": pq_src})

    if per == "1m":
        pq_bars, pq_src = read_bars_parquet(
            sym,
            "minute1",
            from_d,
            to_d,
            limit,
            kind=kind_s,
            exchange=exchange_s,
            daily=False,
        )
        if pq_bars:
            return _ok(pq_bars, pq_src)
        rows = _query_bars("1m", sym, from_d, to_d, limit)
        bars = _to_api_bars(rows, daily=False)
        return _ok(bars, "history_db" if bars else "none", {"fallback_from": pq_src})

    # Aggregate from 1m (parquet preferred; minute5 dataset is sparse).
    minutes = AGG_MINUTES[per]
    raw_limit = min(limit * minutes, MAX_LIMIT)
    pq_bars, pq_src = read_bars_parquet(
        sym,
        "minute1",
        from_d,
        to_d,
        raw_limit,
        kind=kind_s,
        exchange=exchange_s,
        daily=False,
    )
    if pq_bars:
        buckets: dict[int, dict[str, Any]] = {}
        for b in pq_bars:
            bucket = (b["ts"] // (minutes * 60)) * (minutes * 60)
            cur = buckets.get(bucket)
            if cur is None:
                buckets[bucket] = {
                    "ts": bucket,
                    "o": b["o"],
                    "h": b["h"],
                    "l": b["l"],
                    "c": b["c"],
                    "v": b["v"],
                }
            else:
                cur["h"] = max(cur["h"], b["h"])
                cur["l"] = min(cur["l"], b["l"])
                cur["c"] = b["c"]
                cur["v"] += b["v"]
        bars = [buckets[k] for k in sorted(buckets)]
        if len(bars) > limit:
            bars = bars[-limit:]
        return _ok(bars, pq_src, {"derived_from": "minute1"})

    rows = _query_bars("1m", sym, from_d, to_d, raw_limit)
    bars = _aggregate(rows, minutes)
    if len(bars) > limit:
        bars = bars[-limit:]
    return _ok(
        bars, "history_db" if bars else "none", {"fallback_from": pq_src}
    )
