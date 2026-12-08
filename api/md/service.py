"""MdService: choose CTP feed or mock, expose status for /api/health and SSE."""

from __future__ import annotations

import sys
import threading
from typing import Any, Dict, Iterable, Optional, Set

from .bus import TickBus, parse_inst_query
from .config import MdSettings, load_md_settings
from .ctp_feed import CtpFeed, can_attempt_ctp
from .mock_feed import MockFeed


class MdService:
    def __init__(self, settings: Optional[MdSettings] = None) -> None:
        self.settings = settings or load_md_settings()
        self.bus = TickBus()
        self._lock = threading.Lock()
        self._mode = "mock"  # mock | ctp
        self._note = ""
        self._mock: Optional[MockFeed] = None
        self._ctp: Optional[CtpFeed] = None
        self._started = False

    def start(self) -> None:
        with self._lock:
            if self._started:
                return
            # Re-read deploy/config at start so a late hongyuan.local.toml
            # (written after process import) is not stuck on mock forever.
            self.settings = load_md_settings()
            instruments = parse_inst_query(None, self.settings.default_inst)
            instruments.add(self.settings.corn_main)

            if can_attempt_ctp(self.settings):
                try:
                    feed = CtpFeed(self.bus, self.settings, instruments)
                    feed.start()
                    self._ctp = feed
                    self._mode = "ctp"
                    self._note = "CTP MdApi via mystabx-md-feed"
                    sys.stderr.write("[mystabx-api] md feed: CTP (mystabx-md-feed)\n")
                except Exception as exc:
                    self._note = f"CTP attempt failed ({exc}); falling back to mock"
                    sys.stderr.write(f"[mystabx-api] {self._note}\n")
                    self._start_mock_locked(instruments)
            else:
                reasons = []
                if not self.settings.ctp_frameworks_present:
                    reasons.append("CTP frameworks/.so missing")
                if not self.settings.hongyuan_local_present:
                    reasons.append("hongyuan.local.toml missing")
                if self.settings.ctp_assets_ready and not self.settings.md_feed_bin:
                    reasons.append("mystabx-md-feed not built")
                if self.settings.ctp_assets_ready and not (
                    self.settings.user_id and self.settings.password
                ):
                    reasons.append("CTP credentials empty")
                self._note = "mock ticks (" + "; ".join(reasons or ["default"]) + ")"
                self._start_mock_locked(instruments)
                sys.stderr.write(f"[mystabx-api] md feed: {self._note}\n")
            self._started = True

    def _start_mock_locked(self, instruments: Set[str]) -> None:
        self._mode = "mock"
        self._mock = MockFeed(self.bus, instruments)
        self._mock.start()

    def stop(self) -> None:
        with self._lock:
            if self._ctp:
                self._ctp.stop()
                self._ctp = None
            if self._mock:
                self._mock.stop()
                self._mock = None
            self._started = False

    def ensure_instruments(self, instruments: Iterable[str]) -> None:
        with self._lock:
            if self._mock:
                self._mock.ensure_instruments(instruments)
            if self._ctp:
                self._ctp.ensure_instruments(instruments)

    def trading_env(self) -> str:
        """Badge env: mock ⇒ sim; ctp ⇒ hongyuan env_mode. Never equate ctp with live."""
        if self._mode != "ctp":
            return "sim"
        return self.settings.trading_env

    def status(self) -> Dict[str, Any]:
        return {
            "mode": self._mode,
            "note": self._note,
            "corn_main": self.settings.corn_main,
            "default_inst": self.settings.default_inst,
            "ctp_frameworks": self.settings.ctp_frameworks_present,
            "hongyuan_local": self.settings.hongyuan_local_present,
            "md_feed_bin": bool(self.settings.md_feed_bin),
            "env_mode": self.settings.env_mode,
            "trading_env": self.trading_env(),
            "subscribers": self.bus.subscriber_count(),
        }
