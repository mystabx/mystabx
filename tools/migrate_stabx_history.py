#!/usr/bin/env python3
"""Resumable Stabx → mystabx historical data migration (same-volume mv preferred).

Safety:
  - Dry-run by default. Real run requires --execute --i-understand-rm.
  - Only deletes under SRC after successful placement at DST.
  - Never deletes DST. Never touches unrelated Stabx folders.
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import time
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Optional

DEFAULT_SRC = Path("/Users/x/Documents/Stabx/v-c++/mystabx/data")
DEFAULT_DST = Path("/Users/x/Documents/mystabx/data")

PARQUET_MAGIC = b"PAR1"


@dataclass(frozen=True)
class Unit:
    unit_id: str
    phase: str
    src: Path
    dst: Path
    kind: str  # dir | file


def utc_now() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def same_device(a: Path, b: Path) -> bool:
    return os.stat(a).st_dev == os.stat(b).st_dev


def ensure_parent(path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)


def list_symbol_dirs(root: Path) -> list[Path]:
    if not root.is_dir():
        return []
    out: list[Path] = []
    try:
        for entry in sorted(root.iterdir()):
            if entry.is_dir() and entry.name.startswith("symbol="):
                out.append(entry)
    except FileNotFoundError:
        pass
    return out


def list_exchange_symbol_units(kind_root: Path) -> list[Path]:
    """kind=*/exchange=*/symbol=* → each symbol=* dir is a unit."""
    if not kind_root.is_dir():
        return []
    units: list[Path] = []
    try:
        for exchange in sorted(kind_root.iterdir()):
            if not exchange.is_dir() or not exchange.name.startswith("exchange="):
                continue
            for sym in sorted(exchange.iterdir()):
                if sym.is_dir() and sym.name.startswith("symbol="):
                    units.append(sym)
    except FileNotFoundError:
        pass
    return units


def discover_units(src: Path, dst: Path) -> list[Unit]:
    units: list[Unit] = []

    # Phase 0: meta + manifest
    meta_src = src / "meta"
    if meta_src.exists():
        units.append(
            Unit("meta", "00_meta", meta_src, dst / "meta", "dir")
        )
    manifest_src = src / "manifest.json"
    if manifest_src.exists():
        units.append(
            Unit(
                "manifest.json",
                "00_meta",
                manifest_src,
                dst / "manifest.json",
                "file",
            )
        )

    # Phase 1: daily / minute5 (flat symbol=*)
    for kind in ("daily", "minute5"):
        root = src / "history" / kind
        for sym in list_symbol_dirs(root):
            rel = sym.relative_to(src)
            units.append(
                Unit(
                    str(rel),
                    f"01_{kind}",
                    sym,
                    dst / rel,
                    "dir",
                )
            )

    # Phase 2: minute1 continuous then listed (Hive), near-live later
    for kind_name in ("continuous", "listed"):
        kind_root = src / "history" / "minute1" / f"kind={kind_name}"
        for sym in list_exchange_symbol_units(kind_root):
            rel = sym.relative_to(src)
            units.append(
                Unit(
                    str(rel),
                    f"02_minute1_{kind_name}",
                    sym,
                    dst / rel,
                    "dir",
                )
            )

    # Phase 3: tick continuous then listed
    for kind_name in ("continuous", "listed"):
        kind_root = src / "history" / "tick" / f"kind={kind_name}"
        for sym in list_exchange_symbol_units(kind_root):
            rel = sym.relative_to(src)
            units.append(
                Unit(
                    str(rel),
                    f"03_tick_{kind_name}",
                    sym,
                    dst / rel,
                    "dir",
                )
            )

    # Phase 4: near-live flat symbol=* under tick then minute1
    for kind in ("tick", "minute1"):
        root = src / "history" / kind
        for sym in list_symbol_dirs(root):
            rel = sym.relative_to(src)
            units.append(
                Unit(
                    str(rel),
                    f"04_nearlive_{kind}",
                    sym,
                    dst / rel,
                    "dir",
                )
            )

    # Phase 5: ticks CSV tree (one unit for whole dir, or per child)
    ticks_src = src / "ticks"
    if ticks_src.is_dir():
        children = sorted(
            [p for p in ticks_src.iterdir() if not p.name.startswith(".")]
        )
        if children:
            for child in children:
                rel = child.relative_to(src)
                units.append(
                    Unit(
                        str(rel),
                        "05_ticks_csv",
                        child,
                        dst / rel,
                        "dir" if child.is_dir() else "file",
                    )
                )
        else:
            units.append(
                Unit("ticks", "05_ticks_csv", ticks_src, dst / "ticks", "dir")
            )

    # Phase 6: history_db
    hdb = src / "history_db"
    if hdb.exists():
        dst_hdb = dst / "history_db"
        if dst_hdb.exists() and any(dst_hdb.iterdir()):
            dst_hdb = dst / "history_db_imported"
        units.append(
            Unit("history_db", "06_history_db", hdb, dst_hdb, "dir")
        )

    # Phase 7: quant DB (never overwrite live)
    qdb = src / "mystabx_quant.db"
    if qdb.exists():
        units.append(
            Unit(
                "mystabx_quant.db",
                "07_quant_db",
                qdb,
                dst / "mystabx_quant_imported.db",
                "file",
            )
        )
    for suffix in ("-shm", "-wal"):
        side = src / f"mystabx_quant.db{suffix}"
        if side.exists() and side.stat().st_size > 0:
            units.append(
                Unit(
                    f"mystabx_quant.db{suffix}",
                    "07_quant_db",
                    side,
                    dst / f"mystabx_quant_imported.db{suffix}",
                    "file",
                )
            )

    return units


def load_done(state_path: Path) -> set[str]:
    done: set[str] = set()
    if not state_path.is_file():
        return done
    with state_path.open("r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                rec = json.loads(line)
            except json.JSONDecodeError:
                continue
            if rec.get("status") == "DONE" and "unit_id" in rec:
                done.add(rec["unit_id"])
    return done


def append_state(state_path: Path, record: dict) -> None:
    state_path.parent.mkdir(parents=True, exist_ok=True)
    with state_path.open("a", encoding="utf-8") as f:
        f.write(json.dumps(record, ensure_ascii=False) + "\n")
        f.flush()
        os.fsync(f.fileno())


def count_files_fast(path: Path, limit: int = 10_000) -> int:
    """Count files with an upper bound to keep per-unit verify cheap."""
    if path.is_file():
        return 1
    n = 0
    for _root, _dirs, files in os.walk(path):
        n += len(files)
        if n >= limit:
            return n
    return n


def du_bytes(path: Path) -> int:
    """Prefer `du -sk` (metadata) over Python walk."""
    try:
        out = subprocess.check_output(
            ["du", "-sk", str(path)],
            text=True,
            stderr=subprocess.DEVNULL,
        )
        kb = int(out.split()[0])
        return kb * 1024
    except (subprocess.CalledProcessError, FileNotFoundError, ValueError, IndexError):
        if path.is_file():
            try:
                return path.stat().st_size
            except OSError:
                return 0
        return 0


def spot_check_parquet(path: Path) -> Optional[str]:
    """Return None if OK / N/A, else error string. Checks first parquet only."""
    if path.is_file():
        candidates = [path] if path.suffix == ".parquet" else []
    else:
        candidates = []
        for root, _dirs, files in os.walk(path):
            for name in files:
                if name.endswith(".parquet"):
                    candidates.append(Path(root) / name)
                    break
            if candidates:
                break
    if not candidates:
        return None
    p = candidates[0]
    try:
        with p.open("rb") as f:
            head = f.read(4)
            f.seek(-4, os.SEEK_END)
            tail = f.read(4)
        if head != PARQUET_MAGIC or tail != PARQUET_MAGIC:
            return f"bad parquet magic: {p}"
    except OSError as e:
        return f"parquet read failed: {p}: {e}"
    return None


def src_writers_present(src: Path) -> list[str]:
    """Return process descriptions holding files under SRC history near-live areas."""
    targets = [
        src / "history" / "tick",
        src / "history" / "minute1",
    ]
    hits: list[str] = []
    # Prefer pgrep for mystabx binaries that might bind SRC (legacy path)
    try:
        out = subprocess.check_output(
            ["pgrep", "-lf", "mystabx|Stabx"],
            text=True,
            stderr=subprocess.DEVNULL,
        )
        for line in out.splitlines():
            if "Stabx/v-c++/mystabx" in line or (
                "mystabx" in line.lower()
                and str(src) in line
            ):
                hits.append(line.strip())
    except (subprocess.CalledProcessError, FileNotFoundError):
        pass

    # lsof without +D (too slow); match open paths
    try:
        out = subprocess.check_output(
            ["lsof", "-n"],
            text=True,
            stderr=subprocess.DEVNULL,
        )
        needles = [str(t) for t in targets]
        for line in out.splitlines():
            if any(n in line for n in needles):
                # ignore our own tooling
                if any(
                    skip in line
                    for skip in (
                        "migrate_stabx",
                        "find ",
                        "rg ",
                        "cursor-agent",
                        "lsof",
                    )
                ):
                    continue
                hits.append(line.strip())
    except (subprocess.CalledProcessError, FileNotFoundError):
        pass
    # unique preserve order
    seen: set[str] = set()
    uniq: list[str] = []
    for h in hits:
        if h not in seen:
            seen.add(h)
            uniq.append(h)
    return uniq


def try_stop_safe_writers(hits: list[str]) -> tuple[list[str], list[str]]:
    """Stop only obvious user leftover find/du under SRC; never kill DST servers."""
    stopped: list[str] = []
    remaining: list[str] = []
    for line in hits:
        parts = line.split()
        if not parts:
            remaining.append(line)
            continue
        try:
            pid = int(parts[0])
        except ValueError:
            # lsof format: COMMAND PID ...
            try:
                pid = int(parts[1])
            except (ValueError, IndexError):
                remaining.append(line)
                continue
        cmd = line.lower()
        # Only kill leftover scanners on SRC, never mystabx servers
        if any(x in cmd for x in (" find ", "/usr/bin/find", " du ", "/usr/bin/du")):
            try:
                os.kill(pid, 15)
                stopped.append(line)
                continue
            except OSError:
                remaining.append(line)
                continue
        remaining.append(line)
    return stopped, remaining


def move_unit(unit: Unit, use_copy: bool) -> tuple[str, Optional[str]]:
    """Returns (method, error). Size measured after successful placement."""
    src, dst = unit.src, unit.dst
    if not src.exists():
        if dst.exists():
            return ("already_at_dst", None)
        return ("missing", f"SRC missing: {src}")

    if dst.exists():
        return ("conflict", f"DST already exists: {dst}")

    ensure_parent(dst)

    if not use_copy and same_device(src if src.is_dir() else src.parent, dst.parent):
        try:
            os.rename(src, dst)
            return ("mv", None)
        except OSError as e:
            err_mv = str(e)
    else:
        err_mv = "cross-device or forced copy"

    try:
        if unit.kind == "dir":
            shutil.copytree(src, dst, symlinks=True)
        else:
            shutil.copy2(src, dst)
    except OSError as e:
        return ("copy_failed", f"mv failed ({err_mv}); copy failed: {e}")

    return ("copy", None)


def verify_unit(unit: Unit, do_parquet: bool) -> tuple[Optional[str], int]:
    """Returns (error, file_count)."""
    if not unit.dst.exists():
        return ("DST missing after move", 0)
    if unit.kind == "dir":
        try:
            next(unit.dst.iterdir())
        except StopIteration:
            return ("DST dir empty", 0)
        except OSError as e:
            return (f"DST unreadable: {e}", 0)
    n = count_files_fast(unit.dst)
    if do_parquet:
        pq_err = spot_check_parquet(unit.dst)
        if pq_err:
            return (pq_err, n)
    return (None, n)


def rm_src_after_copy(unit: Unit) -> Optional[str]:
    """Permanent delete SRC only after DST verified. Never touch DST."""
    src = unit.src
    # Hard safety: must be under .../Stabx/.../data/
    resolved = str(src.resolve())
    if "/Stabx/" not in resolved or "/mystabx/data" not in resolved:
        return f"refusing rm outside SRC data tree: {resolved}"
    if not src.exists():
        return None
    try:
        if unit.kind == "dir":
            shutil.rmtree(src)
        else:
            src.unlink()
    except OSError as e:
        return f"rm failed: {e}"
    return None


def format_bytes(n: int) -> str:
    units = ["B", "KB", "MB", "GB", "TB"]
    x = float(n)
    for u in units:
        if x < 1024 or u == units[-1]:
            return f"{x:.2f}{u}"
        x /= 1024
    return f"{n}B"


def run(args: argparse.Namespace) -> int:
    src = Path(args.src).resolve()
    dst = Path(args.dst).resolve()
    state_path = dst / ".migrate" / "state.jsonl"
    log_path = dst / ".migrate" / "migrate.log"

    if not src.is_dir():
        print(f"ERROR: SRC not found: {src}", file=sys.stderr)
        return 2

    dst.mkdir(parents=True, exist_ok=True)
    (dst / ".migrate").mkdir(parents=True, exist_ok=True)

    execute = bool(args.execute)
    if execute and not args.i_understand_rm:
        print(
            "ERROR: --execute requires --i-understand-rm (permanent SRC delete after verify).",
            file=sys.stderr,
        )
        return 2

    units = discover_units(src, dst)
    done = load_done(state_path)
    pending = [u for u in units if u.unit_id not in done]

    print(f"SRC={src}")
    print(f"DST={dst}")
    print(f"same_device={same_device(src, dst)}")
    print(f"units_total={len(units)} already_done={len(done)} pending={len(pending)}")
    print(f"mode={'EXECUTE' if execute else 'DRY-RUN'}")
    print(f"state={state_path}")

    # Near-live writer check (before migrating phase 04)
    nearlive_pending = [u for u in pending if u.phase.startswith("04_")]
    skip_nearlive = False
    if nearlive_pending:
        hits = src_writers_present(src)
        if hits:
            stopped, remaining = try_stop_safe_writers(hits)
            if stopped:
                print(f"stopped_safe_scanners={len(stopped)}")
            if remaining:
                print("WARN: writers still on SRC near-live paths; will SKIP near-live units:")
                for h in remaining[:20]:
                    print(f"  {h}")
                skip_nearlive = True
            else:
                # re-check
                time.sleep(0.5)
                hits2 = src_writers_present(src)
                if hits2:
                    print("WARN: writers remain after stop attempt; SKIP near-live")
                    skip_nearlive = True

    stats = {
        "done": 0,
        "failed": 0,
        "skipped": 0,
        "bytes": 0,
    }
    t0 = time.time()
    total_pending = len(pending)

    def log(msg: str) -> None:
        line = f"[{utc_now()}] {msg}"
        print(line, flush=True)
        with log_path.open("a", encoding="utf-8") as f:
            f.write(line + "\n")

    for i, unit in enumerate(pending, 1):
        if skip_nearlive and unit.phase.startswith("04_"):
            rec = {
                "ts": utc_now(),
                "unit_id": unit.unit_id,
                "phase": unit.phase,
                "status": "SKIPPED",
                "reason": "src_writers_present",
                "src": str(unit.src),
                "dst": str(unit.dst),
            }
            if execute:
                append_state(state_path, rec)
            stats["skipped"] += 1
            log(f"SKIP [{i}/{total_pending}] {unit.unit_id}")
            continue

        if not execute:
            stats["done"] += 1
            if i <= 5 or i % 500 == 0 or i == total_pending:
                log(f"DRY [{i}/{total_pending}] {unit.phase} {unit.unit_id}")
            continue

        method, err = move_unit(unit, use_copy=False)
        if err:
            # If conflict and DST looks complete with SRC gone, mark DONE
            if method == "conflict" and unit.dst.exists() and not unit.src.exists():
                files = count_files_fast(unit.dst)
                append_state(
                    state_path,
                    {
                        "ts": utc_now(),
                        "unit_id": unit.unit_id,
                        "phase": unit.phase,
                        "status": "DONE",
                        "method": "already_at_dst",
                        "files": files,
                        "src": str(unit.src),
                        "dst": str(unit.dst),
                    },
                )
                stats["done"] += 1
                log(f"DONE(already) [{i}/{total_pending}] {unit.unit_id}")
                continue
            append_state(
                state_path,
                {
                    "ts": utc_now(),
                    "unit_id": unit.unit_id,
                    "phase": unit.phase,
                    "status": "FAILED",
                    "error": err,
                    "method": method,
                    "src": str(unit.src),
                    "dst": str(unit.dst),
                },
            )
            stats["failed"] += 1
            log(f"FAIL [{i}/{total_pending}] {unit.unit_id}: {err}")
            continue

        # Spot-check parquet for first units of each phase and every 200th
        do_pq = (i <= 3) or (i % 200 == 0) or unit.phase.startswith("00_")
        v_err, files = verify_unit(unit, do_parquet=do_pq)
        if v_err:
            append_state(
                state_path,
                {
                    "ts": utc_now(),
                    "unit_id": unit.unit_id,
                    "phase": unit.phase,
                    "status": "FAILED",
                    "error": f"verify: {v_err}",
                    "method": method,
                    "src": str(unit.src),
                    "dst": str(unit.dst),
                },
            )
            stats["failed"] += 1
            log(f"FAIL(verify) [{i}/{total_pending}] {unit.unit_id}: {v_err}")
            continue

        if method == "copy":
            rm_err = rm_src_after_copy(unit)
            if rm_err:
                append_state(
                    state_path,
                    {
                        "ts": utc_now(),
                        "unit_id": unit.unit_id,
                        "phase": unit.phase,
                        "status": "FAILED",
                        "error": rm_err,
                        "method": method,
                        "note": "DST ok but SRC rm failed",
                        "src": str(unit.src),
                        "dst": str(unit.dst),
                    },
                )
                stats["failed"] += 1
                log(f"FAIL(rm) [{i}/{total_pending}] {unit.unit_id}: {rm_err}")
                continue

        # Size only periodically (du on every symbol is too slow for ~20k units)
        nbytes = 0
        if i <= 20 or i % 500 == 0 or i == total_pending:
            nbytes = du_bytes(unit.dst)

        append_state(
            state_path,
            {
                "ts": utc_now(),
                "unit_id": unit.unit_id,
                "phase": unit.phase,
                "status": "DONE",
                "method": method,
                "bytes": nbytes if nbytes else None,
                "files": files,
                "src": str(unit.src),
                "dst": str(unit.dst),
            },
        )
        stats["done"] += 1
        stats["bytes"] += nbytes

        if i <= 20 or i % 100 == 0 or i == total_pending:
            elapsed = time.time() - t0
            rate = stats["done"] / elapsed if elapsed > 0 else 0
            log(
                f"DONE [{i}/{total_pending}] {unit.phase} {unit.unit_id} "
                f"method={method} files={files} "
                f"rate={rate:.1f}/s fail={stats['failed']} skip={stats['skipped']}"
            )

    # End-of-run size: prefer DST history du (accurate after mv)
    if execute and (dst / "history").exists():
        dst_hist_bytes = du_bytes(dst / "history")
        extra = 0
        for p in (
            dst / "meta",
            dst / "manifest.json",
            dst / "ticks",
            dst / "history_db",
            dst / "history_db_imported",
            dst / "mystabx_quant_imported.db",
        ):
            if p.exists():
                extra += du_bytes(p)
        stats["bytes"] = dst_hist_bytes + extra

    leftovers: list[str] = []
    src_hist = src / "history"
    emptied = True
    if src_hist.exists():
        for root, dirs, files in os.walk(src_hist):
            for name in files:
                if name == ".DS_Store":
                    continue
                leftovers.append(str(Path(root) / name))
            for d in dirs:
                if d.startswith("symbol="):
                    leftovers.append(str(Path(root) / d))
            if len(leftovers) >= 40:
                break
        emptied = len(leftovers) == 0

    # Also note other SRC data leftovers in scope
    for name in ("meta", "manifest.json", "ticks", "history_db", "mystabx_quant.db"):
        p = src / name
        if p.exists():
            leftovers.append(str(p))

    print("--- SUMMARY ---")
    print(f"migrated={stats['done']} failed={stats['failed']} skipped={stats['skipped']}")
    print(f"bytes_moved_approx={stats['bytes']} ({format_bytes(stats['bytes'])})")
    print(f"elapsed_s={time.time() - t0:.1f}")
    print(f"src_history_emptied={emptied}")
    if leftovers:
        print(f"leftover_count_sample={len(leftovers)}")
        for p in leftovers[:30]:
            print(f"  leftover: {p}")

    summary_path = dst / ".migrate" / "summary.json"
    summary = {
        "ts": utc_now(),
        "migrated": stats["done"],
        "failed": stats["failed"],
        "skipped": stats["skipped"],
        "bytes_moved_approx": stats["bytes"],
        "src_history_emptied": emptied,
        "execute": execute,
        "units_total": len(units),
        "already_done_at_start": len(done),
        "leftovers_sample": leftovers[:30],
    }
    summary_path.write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    print(f"summary={summary_path}")

    if stats["failed"]:
        return 1
    return 0


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--src", default=str(DEFAULT_SRC))
    p.add_argument("--dst", default=str(DEFAULT_DST))
    p.add_argument(
        "--execute",
        action="store_true",
        help="Perform mv/rm (default is dry-run)",
    )
    p.add_argument(
        "--i-understand-rm",
        action="store_true",
        help="Acknowledge permanent SRC deletion after verified placement",
    )
    p.add_argument(
        "--plan-only",
        action="store_true",
        help="Print unit counts by phase and exit",
    )
    return p


def main() -> int:
    args = build_parser().parse_args()
    if args.plan_only:
        src = Path(args.src).resolve()
        dst = Path(args.dst).resolve()
        units = discover_units(src, dst)
        from collections import Counter

        c = Counter(u.phase for u in units)
        print(f"units_total={len(units)}")
        for phase, n in sorted(c.items()):
            print(f"  {phase}: {n}")
        return 0
    return run(args)


if __name__ == "__main__":
    sys.exit(main())
