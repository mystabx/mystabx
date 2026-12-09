"""CTP Md bridge: spawn mystabx-md-feed when frameworks + hongyuan.local.toml exist.

JSONL on stdout → TickBus. Falls back is handled by MdService (mock).
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
import threading
from datetime import datetime, timezone
from pathlib import Path
from typing import Iterable, List, Optional, Set

from .bus import TickBus
from .config import MdSettings, ROOT

try:
    from zoneinfo import ZoneInfo

    SH_TZ = ZoneInfo("Asia/Shanghai")
except Exception:  # pragma: no cover
    SH_TZ = timezone.utc


class CtpFeed:
    """Subprocess bridge to C++ mystabx-md-feed (OnRtnDepthMarketData → JSONL)."""

    def __init__(self, bus: TickBus, settings: MdSettings, instruments: Iterable[str]) -> None:
        self._bus = bus
        self._settings = settings
        self._instruments: Set[str] = {i.strip() for i in instruments if i.strip()}
        self._stop = threading.Event()
        self._thread: Optional[threading.Thread] = None
        self._proc: Optional[subprocess.Popen] = None
        self._err: Optional[str] = None

    @property
    def error(self) -> Optional[str]:
        return self._err

    def start(self) -> None:
        if not self._settings.md_feed_bin:
            self._err = "mystabx-md-feed binary not found (build with -DMYSTABX_WITH_CTP=ON)"
            raise RuntimeError(self._err)
        if not self._settings.user_id or not self._settings.password:
            self._err = "CTP user/password missing (hongyuan.local.toml or MYSTABX_CTP_*)"
            raise RuntimeError(self._err)
        if self._thread and self._thread.is_alive():
            return
        self._stop.clear()
        self._thread = threading.Thread(target=self._supervise, name="md-ctp", daemon=True)
        self._thread.start()

    def stop(self) -> None:
        self._stop.set()
        proc = self._proc
        if proc and proc.poll() is None:
            try:
                proc.terminate()
            except OSError:
                pass
            try:
                proc.wait(timeout=2.0)
            except Exception:
                try:
                    proc.kill()
                except OSError:
                    pass
        if self._thread:
            self._thread.join(timeout=3.0)

    def ensure_instruments(self, instruments: Iterable[str]) -> None:
        fresh: List[str] = []
        for inst in instruments:
            inst = inst.strip()
            if not inst or inst in self._instruments:
                continue
            self._instruments.add(inst)
            fresh.append(inst)
        self._write_subs(fresh)

    def _write_subs(self, instruments: Iterable[str]) -> None:
        proc = self._proc
        if not proc or not proc.stdin or proc.poll() is not None:
            return
        try:
            for inst in instruments:
                inst = inst.strip()
                if inst:
                    proc.stdin.write(f"sub {inst}\n")
            proc.stdin.flush()
        except (OSError, ValueError):
            return

    def _supervise(self) -> None:
        fails = 0
        while not self._stop.is_set():
            got = self._run_once()
            if self._stop.is_set():
                break
            if got:
                fails = 0
            else:
                fails += 1
            if fails >= 5:
                self._err = "md-feed exited repeatedly"
                sys.stderr.write(f"[mystabx-api] {self._err}\n")
                return
            self._stop.wait(min(16, 2**fails))

    def _run_once(self) -> bool:
        assert self._settings.md_feed_bin is not None
        self._settings.flow_dir.mkdir(parents=True, exist_ok=True)
        inst_arg = ",".join(sorted(self._instruments))
        env = os.environ.copy()
        # Pass credentials via env so they do not appear in `ps` argv.
        env["MYSTABX_CTP_USER"] = self._settings.user_id
        env["MYSTABX_CTP_PASSWORD"] = self._settings.password
        fw_dir = ROOT / "third_party" / "ctp" / "macos-universal" / "lib"
        if fw_dir.is_dir():
            # macOS framework lookup for thostmduserapi_se
            prev = env.get("DYLD_FRAMEWORK_PATH", "")
            env["DYLD_FRAMEWORK_PATH"] = (
                str(fw_dir) if not prev else f"{fw_dir}:{prev}"
            )
        cmd: List[str] = [
            str(self._settings.md_feed_bin),
            "--front",
            self._settings.md_front,
            "--broker",
            self._settings.broker_id,
            "--flow",
            str(self._settings.flow_dir),
            "--inst",
            inst_arg,
        ]
        sys.stderr.write(
            f"[mystabx-api] starting CTP md-feed bin={self._settings.md_feed_bin.name} "
            f"front={self._settings.md_front} inst={inst_arg}\n"
        )
        try:
            self._proc = subprocess.Popen(
                cmd,
                stdin=subprocess.PIPE,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                env=env,
                text=True,
                bufsize=1,
            )
        except OSError as exc:
            self._err = f"failed to spawn md-feed: {exc}"
            sys.stderr.write(f"[mystabx-api] {self._err}\n")
            return False

        assert self._proc.stdout is not None
        got = False
        # Drain stderr in background so the pipe never blocks.
        threading.Thread(
            target=self._drain_stderr, args=(self._proc,), name="md-ctp-err", daemon=True
        ).start()

        for line in self._proc.stdout:
            if self._stop.is_set():
                break
            line = line.strip()
            if not line:
                continue
            try:
                tick = json.loads(line)
            except json.JSONDecodeError:
                continue
            if not isinstance(tick, dict):
                continue
            tick.setdefault("source", "ctp")
            if "ts" not in tick:
                tick["ts"] = datetime.now(tz=SH_TZ).isoformat(timespec="milliseconds")
            self._bus.publish(tick)
            got = True

        code = self._proc.poll()
        if code not in (0, None) and not self._stop.is_set():
            self._err = f"md-feed exited with code {code}"
            sys.stderr.write(f"[mystabx-api] {self._err}\n")
        return got

    def _drain_stderr(self, proc: subprocess.Popen) -> None:
        if not proc.stderr:
            return
        for line in proc.stderr:
            sys.stderr.write(f"[mystabx-md-feed] {line}")


def can_attempt_ctp(settings: MdSettings) -> bool:
    return bool(
        settings.ctp_assets_ready
        and settings.md_feed_bin
        and settings.user_id
        and settings.password
    )
