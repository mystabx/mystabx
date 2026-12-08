"""Load MD SSE defaults and detect CTP readiness (no secrets logged)."""

from __future__ import annotations

import os
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, Optional

# Repo root: api/md/config.py → parents[2]
ROOT = Path(__file__).resolve().parents[2]

# 国内玉米主力：DCE cYYMM。写死可改；换月后改 deploy/config/md.toml(.local) 或环境变量。
DEFAULT_CORN_MAIN = "c2705"


def normalize_trading_env(raw: Optional[str]) -> str:
    """Normalize env_mode / trading_env; unknown → sim (safe default)."""
    v = (raw or "").strip().lower().replace(" ", "")
    if v in ("live", "prod", "production", "real"):
        return "live"
    return "sim"


@dataclass(frozen=True)
class MdSettings:
    corn_main: str
    default_inst: str
    ctp_frameworks_present: bool
    hongyuan_local_present: bool
    md_feed_bin: Optional[Path]
    hongyuan_path: Optional[Path]
    md_front: str
    broker_id: str
    # From hongyuan [channel] env_mode / trading_env (sim | live). CTP ≠ live.
    env_mode: str
    user_id: str
    password: str
    flow_dir: Path

    @property
    def ctp_assets_ready(self) -> bool:
        """True when frameworks (or Linux .so) and hongyuan.local.toml both exist."""
        return self.ctp_frameworks_present and self.hongyuan_local_present

    @property
    def trading_env(self) -> str:
        return normalize_trading_env(self.env_mode)


def _simple_toml_map(text: str) -> Dict[str, str]:
    """Minimal flat TOML key=value extractor (Python 3.9; no tomllib)."""
    out: Dict[str, str] = {}
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or line.startswith("["):
            continue
        if "=" not in line:
            continue
        key, _, val = line.partition("=")
        key = key.strip()
        val = val.strip()
        if "#" in val:
            # strip inline comment outside quotes
            in_q = False
            buf = []
            for ch in val:
                if ch == '"':
                    in_q = not in_q
                if ch == "#" and not in_q:
                    break
                buf.append(ch)
            val = "".join(buf).strip()
        if val.startswith('"') and val.endswith('"'):
            val = val[1:-1]
        out[key] = val
    return out


def _expand_env(value: str) -> str:
    if not value:
        return ""
    # ${VAR} or plain
    m = re.fullmatch(r"\$\{([A-Za-z_][A-Za-z0-9_]*)\}", value)
    if m:
        return os.environ.get(m.group(1), "")
    if value.startswith("${") and value.endswith("}"):
        return os.environ.get(value[2:-1], "")
    return value


def _frameworks_present() -> bool:
    ctp = ROOT / "third_party" / "ctp"
    mac_md = ctp / "macos-universal" / "lib" / "thostmduserapi_se.framework"
    lin_md = ctp / "linux-x86_64" / "lib" / "libthostmduserapi_se.so"
    return mac_md.is_dir() or lin_md.is_file()


def _find_md_feed_bin() -> Optional[Path]:
    candidates = [
        ROOT / "build" / "gateway" / "mystabx-md-feed",
        ROOT / "build" / "mystabx-md-feed",
        ROOT / "build" / "bin" / "mystabx-md-feed",
    ]
    for p in candidates:
        if p.is_file() and os.access(p, os.X_OK):
            return p
    return None


def load_md_settings(root: Optional[Path] = None) -> MdSettings:
    root = root or ROOT
    md_example = root / "deploy" / "config" / "md.toml.example"
    md_local = root / "deploy" / "config" / "md.local.toml"
    hy_local = root / "deploy" / "config" / "hongyuan.local.toml"
    hy_example = root / "deploy" / "config" / "hongyuan.toml.example"

    merged: Dict[str, str] = {}
    for path in (md_example, md_local, hy_example, hy_local):
        if path.is_file():
            merged.update(_simple_toml_map(path.read_text(encoding="utf-8")))

    corn = (
        os.environ.get("MYSTABX_CORN_MAIN")
        or merged.get("corn_main")
        or DEFAULT_CORN_MAIN
    ).strip()
    default_inst = (
        os.environ.get("MYSTABX_MD_DEFAULT_INST")
        or merged.get("default_inst")
        or corn
    ).strip()

    user_id = _expand_env(
        os.environ.get("MYSTABX_CTP_USER") or merged.get("user_id") or ""
    )
    password = _expand_env(
        os.environ.get("MYSTABX_CTP_PASSWORD") or merged.get("password") or ""
    )
    broker_id = (merged.get("broker_id") or "3070").strip()
    md_front = (merged.get("md_front") or "tcp://101.230.79.235:32213").strip()
    flow = merged.get("ctp_flow") or "./data/ctp/hongyuan"
    flow_dir = (root / flow).resolve() if not Path(flow).is_absolute() else Path(flow)

    env_mode = normalize_trading_env(
        os.environ.get("MYSTABX_TRADING_ENV")
        or os.environ.get("MYSTABX_ENV_MODE")
        or merged.get("trading_env")
        or merged.get("env_mode")
        or "sim"
    )

    hy_path = hy_local if hy_local.is_file() else None
    # Credentials via env alone also count as "local config present" for bridge attempt
    # when a local.toml exists OR both user+password are exported (still need frameworks).
    local_present = hy_path is not None

    return MdSettings(
        corn_main=corn,
        default_inst=default_inst,
        ctp_frameworks_present=_frameworks_present(),
        hongyuan_local_present=local_present,
        md_feed_bin=_find_md_feed_bin(),
        hongyuan_path=hy_path,
        md_front=md_front,
        broker_id=broker_id,
        env_mode=env_mode,
        user_id=user_id,
        password=password,
        flow_dir=flow_dir,
    )
