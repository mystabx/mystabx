"""Partition-aware Hive Parquet reader for data/history/.

Preferred path for multi-year bars/ticks. Stdlib-safe import: returns empty
when pyarrow is missing. See docs/guides/history-data-read.md.
"""

from __future__ import annotations

import calendar
import re
from datetime import date, datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Iterable, Optional

CN = timezone(timedelta(hours=8))
ROOT = Path(__file__).resolve().parents[2]
HISTORY = ROOT / "data" / "history"
META = ROOT / "data" / "meta"

EXCHANGES = ("SHFE", "DCE", "CZCE", "CFFEX", "INE", "GFEX", "UNKNOWN")

# Soft caps so a single request cannot walk ~500GB / 100k+ files.
MAX_PARTITION_FILES = 120
MAX_TICK_FILES = 14


def pyarrow_available() -> bool:
    try:
        import pyarrow.parquet  # noqa: F401

        return True
    except ImportError:
        return False


def _symbol_variants(symbol: str) -> list[str]:
    raw = (symbol or "").strip()
    if not raw:
        return []
    out: list[str] = []
    for s in (raw, raw.upper(), raw.lower(), raw.capitalize()):
        if s and s not in out:
            out.append(s)
    return out


def _parse_hive_int(name: str, key: str) -> Optional[int]:
    prefix = f"{key}="
    if not name.startswith(prefix):
        return None
    try:
        return int(name[len(prefix) :])
    except ValueError:
        return None


def _month_in_range(
    y: int, m: int, from_d: Optional[date], to_d: Optional[date]
) -> bool:
    first = date(y, m, 1)
    last = date(y, m, calendar.monthrange(y, m)[1])
    if from_d and last < from_d:
        return False
    if to_d and first > to_d:
        return False
    return True


def _day_in_range(y: int, m: int, d: int, from_d: Optional[date], to_d: Optional[date]) -> bool:
    try:
        day = date(y, m, d)
    except ValueError:
        return False
    if from_d and day < from_d:
        return False
    if to_d and day > to_d:
        return False
    return True


def continuous_folder_name(product_or_symbol: str) -> str:
    """Map rb / RB / rb主力连续 → rb主力连续 (Hive continuous symbol)."""
    s = (product_or_symbol or "").strip()
    if not s:
        return ""
    if "主力连续" in s:
        # Normalize product prefix case: RB主力连续 → rb主力连续 (common on disk).
        prefix = s.replace("主力连续", "")
        return f"{prefix.lower()}主力连续"
    # Strip trailing 0 used in some meta continuous codes (AD0 → ad).
    base = re.sub(r"0$", "", s)
    base = re.sub(r"\d{3,4}$", "", base)  # RB2701 → RB (listed → product guess)
    if not base:
        base = s
    return f"{base.lower()}主力连续"


def _near_live_roots(dataset: str, symbol: str) -> list[Path]:
    base = HISTORY / dataset
    roots: list[Path] = []
    for v in _symbol_variants(symbol):
        p = base / f"symbol={v}"
        if p.is_dir() and p not in roots:
            roots.append(p)
    return roots


def _kind_roots(
    dataset: str,
    kind: str,
    symbol: str,
    exchange: Optional[str] = None,
) -> list[Path]:
    """kind=listed|continuous under data/history/{dataset}/."""
    base = HISTORY / dataset / f"kind={kind}"
    if not base.is_dir():
        return []
    roots: list[Path] = []
    symbols = (
        [continuous_folder_name(symbol)]
        if kind == "continuous"
        else _symbol_variants(symbol)
    )
    exchanges = [exchange.upper()] if exchange else list(EXCHANGES)
    for ex in exchanges:
        ex_dir = base / f"exchange={ex}"
        if not ex_dir.is_dir():
            continue
        # Prefer one casing per exchange to avoid triple-reading RB2701/rb2701/Rb2701.
        picked: Optional[Path] = None
        for sym in symbols:
            p = ex_dir / f"symbol={sym}"
            if p.is_dir():
                picked = p
                break
        if picked is not None and picked not in roots:
            roots.append(picked)
            if exchange:
                break
    return roots


def resolve_bar_roots(
    dataset: str,
    symbol: str,
    kind: str = "auto",
    exchange: Optional[str] = None,
) -> list[Path]:
    """Ordered roots: near-live first, then listed/continuous Hive trees."""
    kind_l = (kind or "auto").strip().lower()
    sym = (symbol or "").strip()
    roots: list[Path] = []

    if kind_l == "continuous" or "主力连续" in sym:
        roots.extend(_kind_roots(dataset, "continuous", sym, exchange))
        return roots

    if kind_l in ("auto", "listed", ""):
        roots.extend(_near_live_roots(dataset, sym))
        if kind_l != "listed":
            # Prefer near-live; still attach listed for multi-year prune.
            pass
        roots.extend(_kind_roots(dataset, "listed", sym, exchange))
        if kind_l == "listed":
            # Drop near-live if caller forced listed-only.
            roots = _kind_roots(dataset, "listed", sym, exchange)
    return roots


def iter_month_partitions(
    root: Path,
    from_d: Optional[date],
    to_d: Optional[date],
) -> list[Path]:
    """Return month dirs (…/year=Y/month=M) pruned by range."""
    months: list[Path] = []
    if not root.is_dir():
        return months
    years = sorted(
        (p for p in root.iterdir() if p.is_dir() and p.name.startswith("year=")),
        key=lambda p: _parse_hive_int(p.name, "year") or 0,
    )
    for yp in years:
        y = _parse_hive_int(yp.name, "year")
        if y is None:
            continue
        for mp in sorted(yp.iterdir(), key=lambda p: p.name):
            if not mp.is_dir():
                continue
            m = _parse_hive_int(mp.name, "month")
            if m is None:
                continue
            if not _month_in_range(y, m, from_d, to_d):
                continue
            months.append(mp)
    return months


def _partition_sort_key(path: Path) -> tuple[int, int, int]:
    """year=/month=/day= from a hive path; missing pieces stay 0."""
    y = m = d = 0
    for part in path.parts:
        if part.startswith("year="):
            y = _parse_hive_int(part, "year") or 0
        elif part.startswith("month="):
            m = _parse_hive_int(part, "month") or 0
        elif part.startswith("day="):
            d = _parse_hive_int(part, "day") or 0
    return (y, m, d)


def _trading_day_key(raw: Any) -> Optional[str]:
    if isinstance(raw, datetime):
        return raw.date().isoformat()
    if isinstance(raw, date):
        return raw.isoformat()
    if isinstance(raw, str) and len(raw) >= 10:
        return raw[:10]
    return None


def iter_day_partitions(
    root: Path,
    from_d: Optional[date],
    to_d: Optional[date],
) -> list[Path]:
    days: list[Path] = []
    for mp in iter_month_partitions(root, from_d, to_d):
        y = _parse_hive_int(mp.parent.name, "year")
        m = _parse_hive_int(mp.name, "month")
        if y is None or m is None:
            continue
        # Tick: …/month=M/day=D[/channel=…]/part-*.parquet
        day_dirs = [p for p in mp.iterdir() if p.is_dir() and p.name.startswith("day=")]
        if day_dirs:
            for dp in sorted(day_dirs, key=lambda p: p.name):
                d = _parse_hive_int(dp.name, "day")
                if d is None or not _day_in_range(y, m, d, from_d, to_d):
                    continue
                days.append(dp)
        else:
            # Minute bars: files directly under month=
            days.append(mp)
    return days


def list_parquet_files(dirs: Iterable[Path], limit: int) -> list[Path]:
    files: list[Path] = []
    for d in dirs:
        # Prefer part-0001 / part-*.parquet; skip empty.
        parts = sorted(d.rglob("*.parquet")) if d.is_dir() else []
        # Prefer stable part-0001 over part-tick when both exist in same month.
        parts = sorted(
            parts,
            key=lambda p: (
                0 if p.name.startswith("part-000") else 1,
                str(p),
            ),
        )
        for p in parts:
            files.append(p)
            if len(files) >= limit:
                return files
    return files


def _to_utc_seconds(dt: Any) -> Optional[int]:
    if dt is None:
        return None
    if isinstance(dt, datetime):
        if dt.tzinfo is None:
            dt = dt.replace(tzinfo=CN)
        return int(dt.timestamp())
    if isinstance(dt, date) and not isinstance(dt, datetime):
        # Daily: UTC midnight of calendar date (FE BusinessDay convention).
        return int(datetime(dt.year, dt.month, dt.day, tzinfo=timezone.utc).timestamp())
    if isinstance(dt, str):
        s = dt.strip()
        for fmt in (
            "%Y-%m-%d %H:%M:%S.%f",
            "%Y-%m-%d %H:%M:%S",
            "%Y-%m-%d %H:%M",
            "%Y-%m-%d",
        ):
            try:
                parsed = datetime.strptime(s[:26], fmt)
                if fmt == "%Y-%m-%d":
                    return int(
                        datetime(
                            parsed.year, parsed.month, parsed.day, tzinfo=timezone.utc
                        ).timestamp()
                    )
                return int(parsed.replace(tzinfo=CN).timestamp())
            except ValueError:
                continue
    return None


def _row_bar_from_mapping(row: dict[str, Any], daily: bool) -> Optional[dict[str, Any]]:
    # Schema A (near-live / daily pandas): open_price… + datetime
    # Schema B (listed/continuous): open… + ts / trading_day
    # Schema C (part-tick): open… + trade_date/minute or datetime string
    o = row.get("open_price", row.get("open"))
    h = row.get("high_price", row.get("high"))
    l = row.get("low_price", row.get("low"))
    c = row.get("close_price", row.get("close"))
    v = row.get("volume", 0)
    if o is None or h is None or l is None or c is None:
        return None
    try:
        o_f, h_f, l_f, c_f = float(o), float(h), float(l), float(c)
        v_i = int(float(v or 0))
    except (TypeError, ValueError):
        return None
    if not (c_f > 0):
        return None

    ts: Optional[int] = None
    if daily:
        td = row.get("trading_day") or row.get("datetime") or row.get("trade_date")
        if isinstance(td, datetime):
            ts = int(
                datetime(td.year, td.month, td.day, tzinfo=timezone.utc).timestamp()
            )
        elif isinstance(td, date):
            ts = int(datetime(td.year, td.month, td.day, tzinfo=timezone.utc).timestamp())
        else:
            ts = _to_utc_seconds(td)
    else:
        if row.get("ts") is not None:
            ts = _to_utc_seconds(row.get("ts"))
        if ts is None and row.get("datetime") is not None:
            ts = _to_utc_seconds(row.get("datetime"))
        if ts is None and row.get("trade_date") and row.get("minute"):
            try:
                hm = str(row["minute"]).strip()
                if len(hm) == 4 and hm[1] == ":":
                    hm = f"0{hm}"
                dt = datetime.strptime(
                    f"{str(row['trade_date'])[:10]} {hm}", "%Y-%m-%d %H:%M"
                ).replace(tzinfo=CN)
                ts = int(dt.timestamp())
            except ValueError:
                ts = None
    if ts is None:
        return None
    return {"ts": ts, "o": o_f, "h": h_f, "l": l_f, "c": c_f, "v": max(0, v_i)}


def _read_parquet_rows(path: Path) -> list[dict[str, Any]]:
    import pyarrow.parquet as pq

    pf = pq.ParquetFile(path)
    out: list[dict[str, Any]] = []
    for i in range(pf.num_row_groups):
        table = pf.read_row_group(i)
        cols = table.column_names
        n = table.num_rows
        arrays = {name: table.column(name).to_pylist() for name in cols}
        for r in range(n):
            out.append({name: arrays[name][r] for name in cols})
    return out


def read_bars_parquet(
    symbol: str,
    period_dataset: str,
    from_d: Optional[date],
    to_d: Optional[date],
    limit: int,
    kind: str = "auto",
    exchange: Optional[str] = None,
    daily: bool = False,
) -> tuple[list[dict[str, Any]], str]:
    """Return (bars, source_tag). bars sorted ascending, truncated to limit (tail)."""
    if not pyarrow_available():
        return [], "parquet_unavailable"
    roots = resolve_bar_roots(period_dataset, symbol, kind=kind, exchange=exchange)
    if not roots:
        return [], "parquet_miss"

    dirs: list[Path] = []
    for root in roots:
        if daily:
            # daily/symbol=X/year=Y/part-*.parquet
            years = sorted(
                (p for p in root.iterdir() if p.is_dir() and p.name.startswith("year=")),
                key=lambda p: _parse_hive_int(p.name, "year") or 0,
            )
            for yp in years:
                y = _parse_hive_int(yp.name, "year")
                if y is None:
                    continue
                if from_d and y < from_d.year:
                    continue
                if to_d and y > to_d.year:
                    continue
                dirs.append(yp)
        else:
            dirs.extend(iter_month_partitions(root, from_d, to_d))

    if not dirs and not from_d and not to_d:
        # No range: take latest few month partitions across roots.
        all_months: list[Path] = []
        for root in roots:
            all_months.extend(iter_month_partitions(root, None, None))
        dirs = all_months[-6:]

    files = list_parquet_files(dirs, MAX_PARTITION_FILES)
    if not files:
        return [], "parquet_miss"

    merged: dict[int, dict[str, Any]] = {}
    for path in files:
        try:
            rows = _read_parquet_rows(path)
        except Exception:
            continue
        for raw in rows:
            bar = _row_bar_from_mapping(raw, daily=daily)
            if not bar:
                continue
            ts = int(bar["ts"])
            if from_d or to_d:
                # Filter by calendar day in CN for intraday; UTC date for daily.
                if daily:
                    day = datetime.fromtimestamp(ts, tz=timezone.utc).date()
                else:
                    day = datetime.fromtimestamp(ts, tz=CN).date()
                if from_d and day < from_d:
                    continue
                if to_d and day > to_d:
                    continue
            prev = merged.get(ts)
            if prev is None:
                merged[ts] = bar
    bars = [merged[k] for k in sorted(merged)]
    if len(bars) > limit:
        bars = bars[-limit:]
    if not bars:
        return [], "parquet_empty"
    return bars, "history_parquet"


def read_ticks_parquet(
    symbol: str,
    from_d: Optional[date],
    to_d: Optional[date],
    limit: int,
    kind: str = "auto",
    exchange: Optional[str] = None,
) -> tuple[list[dict[str, Any]], str]:
    if not pyarrow_available():
        return [], "parquet_unavailable"
    roots = resolve_bar_roots("tick", symbol, kind=kind, exchange=exchange)
    if not roots:
        return [], "parquet_miss"

    day_dirs: list[Path] = []
    for root in roots:
        day_dirs.extend(iter_day_partitions(root, from_d, to_d))

    if not from_d and not to_d and day_dirs:
        # Intraday default: one latest partition. Listed tick is often
        # year=/month=/part-*.parquet (no day=); do not walk older months.
        day_dirs = [max(day_dirs, key=_partition_sort_key)]

    files = list_parquet_files(day_dirs, MAX_TICK_FILES)
    if not files:
        return [], "parquet_miss"

    # Collapse to one point per UTC second (last wins) for Lightweight Charts.
    by_ts: dict[int, dict[str, Any]] = {}
    prev_vol: Optional[int] = None
    for path in files:
        try:
            rows = _read_parquet_rows(path)
        except Exception:
            continue

        def sort_key(r: dict[str, Any]) -> tuple[float, str]:
            ts_raw = r.get("ts")
            if isinstance(ts_raw, datetime):
                return (ts_raw.timestamp(), "")
            return (0.0, str(r.get("datetime") or ""))

        for raw in sorted(rows, key=sort_key):
            last = raw.get("last_price")
            try:
                last_f = float(last)
            except (TypeError, ValueError):
                continue
            if not (last_f > 0):
                continue
            ts = _to_utc_seconds(raw.get("datetime"))
            if ts is None:
                ts = _to_utc_seconds(raw.get("ts"))
            if ts is None:
                continue
            td_s = _trading_day_key(raw.get("trading_day"))
            if from_d or to_d:
                day = datetime.fromtimestamp(ts, tz=CN).date()
                if from_d and day < from_d:
                    continue
                if to_d and day > to_d:
                    continue
            try:
                vol = int(float(raw.get("volume") or 0))
            except (TypeError, ValueError):
                vol = 0
            delta = 0
            if prev_vol is not None and vol >= prev_vol:
                delta = vol - prev_vol
            elif prev_vol is not None and vol < prev_vol:
                delta = vol
            prev_vol = vol
            prev = by_ts.get(ts)
            if prev is None:
                by_ts[ts] = {
                    "ts": ts,
                    "o": last_f,
                    "h": last_f,
                    "l": last_f,
                    "c": last_f,
                    "v": delta,
                    "td": td_s,
                }
            else:
                prev["h"] = max(prev["h"], last_f)
                prev["l"] = min(prev["l"], last_f)
                prev["c"] = last_f
                prev["v"] += delta
                if td_s:
                    prev["td"] = td_s

    points = [by_ts[k] for k in sorted(by_ts)]
    if not from_d and not to_d:
        tagged = [str(p["td"]) for p in points if p.get("td")]
        if tagged:
            last_td = max(tagged)
            points = [p for p in points if p.get("td") == last_td]
    if len(points) > limit:
        points = points[-limit:]
    sum_pv = 0.0
    sum_v = 0
    for p in points:
        dv = max(0, int(p["v"]))
        if dv > 0:
            sum_pv += p["c"] * dv
            sum_v += dv
        p["avg"] = (sum_pv / sum_v) if sum_v > 0 else p["c"]
        p.pop("td", None)
    if not points:
        return [], "parquet_empty"
    return points, "history_parquet"
