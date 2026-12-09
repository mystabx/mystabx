#!/usr/bin/env python3
"""Read-only settings catalog for environments and data sources.

Probes deploy/config, env-var presence, and a short manifest sample.
Never prints passwords, tokens, AppID, or auth codes.

CLI:
  python3 api/settings_catalog.py [catalog|environments|data-sources]
  python3 api/settings_catalog.py --self-check
"""

from __future__ import annotations

import json
import os
import sys
import tempfile
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Dict, List, Mapping, Optional, Sequence, Tuple

_API_DIR = Path(__file__).resolve().parent
if str(_API_DIR) not in sys.path:
    sys.path.insert(0, str(_API_DIR))

from md.config import _simple_toml_map, normalize_trading_env  # noqa: E402

ROOT = _API_DIR.parent

PUBLIC_KEYS = {
    "mode",
    "env_code",
    "env_name",
    "env_type",
    "env_mode",
    "trading_env",
    "remark",
    "broker_id",
    "md_front",
    "td_front",
    "bind",
}

STATUS_LABEL = {"wired": "已对接", "ready": "可对接", "planned": "规划中"}

# Manifest is large; only the head is scanned for a source tag.
_MANIFEST_SAMPLE_BYTES = 256 * 1024


def _now_shanghai() -> str:
    tz = timezone(timedelta(hours=8))
    return datetime.now(tz).isoformat(timespec="seconds")


def _env_get(env: Mapping[str, str], *names: str) -> str:
    for name in names:
        val = (env.get(name) or "").strip()
        if val:
            return val
    return ""


def _env_present(env: Mapping[str, str], *names: str) -> bool:
    return bool(_env_get(env, *names))


def _expand(value: str, env: Mapping[str, str]) -> str:
    """Expand a single ${VAR} placeholder from the given env map. Other text is unchanged."""
    text = (value or "").strip()
    if len(text) > 3 and text.startswith("${") and text.endswith("}"):
        return (env.get(text[2:-1]) or "").strip()
    return text


def _read_stack(
    paths: Sequence[Path], env: Mapping[str, str]
) -> Tuple[Dict[str, str], Dict[str, str]]:
    """Return (public map, raw map). Raw may hold secrets; callers must not serialize it."""
    public: Dict[str, str] = {}
    raw: Dict[str, str] = {}
    for path in paths:
        if not path.is_file():
            continue
        try:
            parsed = _simple_toml_map(path.read_text(encoding="utf-8"))
        except OSError:
            continue
        raw.update(parsed)
        for key, val in parsed.items():
            if key in PUBLIC_KEYS:
                public[key] = _expand(val, env)
    return public, raw


def _frameworks_present(root: Path) -> bool:
    ctp = root / "third_party" / "ctp"
    mac_md = ctp / "macos-universal" / "lib" / "thostmduserapi_se.framework"
    lin_md = ctp / "linux-x86_64" / "lib" / "libthostmduserapi_se.so"
    return mac_md.is_dir() or lin_md.is_file()


def _effective_env_mode(env: Mapping[str, str], public: Mapping[str, str]) -> str:
    raw = _env_get(env, "MYSTABX_TRADING_ENV", "MYSTABX_ENV_MODE")
    if not raw:
        raw = (public.get("trading_env") or public.get("env_mode") or "sim")
    return normalize_trading_env(raw)


def _mask_user(user: str) -> str:
    if not user:
        return "未配置"
    if len(user) >= 4:
        return "····" + user[-2:]
    return "已配置"


def _credential_view(
    env: Mapping[str, str],
    raw: Mapping[str, str],
    user_envs: Sequence[str],
    pass_envs: Sequence[str],
) -> Tuple[str, bool, bool, bool]:
    """Return (user_mask, password_ready, app_ready, auth_ready). Does not return secrets."""
    user = _env_get(env, *user_envs) or _expand(raw.get("user_id", ""), env)
    password_ready = _env_present(env, *pass_envs) or bool(_expand(raw.get("password", ""), env))
    app_ready = bool(_env_get(env, "MYSTABX_CTP_APP_ID") or _expand(raw.get("app_id", ""), env))
    auth_ready = bool(
        _env_get(env, "MYSTABX_CTP_AUTH_CODE") or _expand(raw.get("auth_code", ""), env)
    )
    return _mask_user(user), password_ready, app_ready, auth_ready


def _field(
    key: str,
    label: str,
    *,
    value: str = "",
    placeholder: str = "",
    secret: bool = False,
    configured: Optional[bool] = None,
    source: str = "placeholder",
    display: Optional[str] = None,
) -> dict:
    shown = display if display is not None else ("" if secret else value)
    item = {
        "key": key,
        "label": label,
        "value": "" if secret else value,
        "placeholder": placeholder,
        "secret": secret,
        "display": shown,
        "source": source,
    }
    if secret:
        item["configured"] = bool(configured)
        if not shown:
            item["display"] = "已配置（不回传）" if configured else "未配置"
    return item


def _entry(
    *,
    entry_id: str,
    name: str,
    group: str,
    platform: str,
    kind: str,
    kind_label: str,
    status: str,
    provenance: str,
    summary: str,
    default_enabled: bool,
    toggle_enabled: bool,
    fields: List[dict],
    notes: List[str],
    config_example: str = "",
    config_example_present: bool = False,
    config_local: str = "",
    config_local_present: bool = False,
) -> dict:
    return {
        "id": entry_id,
        "name": name,
        "group": group,
        "platform": platform,
        "kind": kind,
        "kind_label": kind_label,
        "status": status,
        "status_label": STATUS_LABEL[status],
        "provenance": provenance,
        "summary": summary,
        "default_enabled": default_enabled,
        "toggle_enabled": toggle_enabled,
        "writable": False,
        "fields": fields,
        "notes": notes,
        "config_example": config_example,
        "config_example_present": config_example_present,
        "config_local": config_local,
        "config_local_present": config_local_present,
    }


def _manifest_sources(root: Path) -> Dict[str, bool]:
    path = root / "data" / "manifest.json"
    found = {"akshare": False, "tushare": False, "ricequant": False}
    if not path.is_file():
        return found
    try:
        with path.open("r", encoding="utf-8", errors="ignore") as handle:
            sample = handle.read(_MANIFEST_SAMPLE_BYTES)
    except OSError:
        return found
    for name in found:
        if f'"source": "{name}"' in sample or f'"source":"{name}"' in sample:
            found[name] = True
    return found


def _env_entries(root: Path, env: Mapping[str, str]) -> List[dict]:
    example = root / "deploy" / "config" / "hongyuan.toml.example"
    local = root / "deploy" / "config" / "hongyuan.local.toml"
    example_rel = "deploy/config/hongyuan.toml.example"
    local_rel = "deploy/config/hongyuan.local.toml"
    public, raw = _read_stack((example, local), env)
    # Template-only public fields, so a live override is not shown on the sim card.
    template_public, _template_raw = _read_stack((example,), env)
    mode = _effective_env_mode(env, public)
    user_mask, password_ready, app_ready, auth_ready = _credential_view(
        env,
        raw,
        ("MYSTABX_CTP_USER",),
        ("MYSTABX_CTP_PASSWORD",),
    )
    # raw maps may hold secrets; drop them before building JSON.
    del raw, _template_raw

    sim_public = public if mode != "live" else template_public
    sim_source = "config" if mode != "live" else "template"
    frameworks = _frameworks_present(root)
    local_present = local.is_file()
    example_present = example.is_file()

    sim_notes = [
        "交易链路当前优先宏源仿真：行情经 mystabx-md-feed，凭证在 hongyuan.local.toml 或 MYSTABX_CTP_*。",
        "CTP SDK " + ("已放在 third_party/ctp。" if frameworks else "未检测到 third_party/ctp 库。"),
    ]
    if local_present:
        sim_notes.append("已发现 hongyuan.local.toml。接口只报告文件在不在，以及账号是否配好。")
    else:
        sim_notes.append("还没有 hongyuan.local.toml。复制 example 到本地填写，不要提交。")
    if mode == "live":
        sim_notes.append("当前合并结果 env_mode=live。仿真卡只展示入库模板，不用本地实盘前置冒充仿真。")

    sim_status = "wired" if example_present else "ready"
    sim = _entry(
        entry_id="hongyuan-sim",
        name="宏源 CTP 仿真",
        group="environment",
        platform="CTP",
        kind="sim",
        kind_label="仿真",
        status=sim_status,
        provenance="live" if example_present else "stub",
        summary="宏源期货 CTP 仿真。公开前置来自配置模板；口令不回传。",
        default_enabled=mode != "live",
        toggle_enabled=True,
        config_example=example_rel,
        config_example_present=example_present,
        config_local=local_rel,
        config_local_present=local_present and mode != "live",
        fields=[
            _field("env_mode", "环境", value="sim", source="catalog", display="sim"),
            _field(
                "broker_id",
                "BrokerID",
                value=sim_public.get("broker_id", ""),
                placeholder="3070",
                source=sim_source if sim_public.get("broker_id") else "placeholder",
            ),
            _field(
                "md_front",
                "行情前置",
                value=sim_public.get("md_front", ""),
                placeholder="tcp://…:port",
                source=sim_source if sim_public.get("md_front") else "placeholder",
            ),
            _field(
                "td_front",
                "交易前置",
                value=sim_public.get("td_front", ""),
                placeholder="tcp://…:port",
                source=sim_source if sim_public.get("td_front") else "placeholder",
            ),
            _field(
                "user_id",
                "账号",
                secret=True,
                configured=user_mask != "未配置",
                display=user_mask,
                placeholder="MYSTABX_CTP_USER",
                source="env_presence",
            ),
            _field(
                "password",
                "口令",
                secret=True,
                configured=password_ready,
                display="已配置（不回传）" if password_ready else "未配置",
                placeholder="MYSTABX_CTP_PASSWORD",
                source="env_presence",
            ),
            _field(
                "app_id",
                "AppID",
                secret=True,
                configured=app_ready,
                display="已配置（不回传）" if app_ready else "未配置",
                placeholder="MYSTABX_CTP_APP_ID",
                source="env_presence",
            ),
            _field(
                "auth_code",
                "认证码",
                secret=True,
                configured=auth_ready,
                display="已配置（不回传）" if auth_ready else "未配置",
                placeholder="MYSTABX_CTP_AUTH_CODE",
                source="env_presence",
            ),
        ],
        notes=sim_notes,
    )

    simnow_user_ready = _env_present(env, "MYSTABX_SIMNOW_USER")
    simnow_pass_ready = _env_present(env, "MYSTABX_SIMNOW_PASSWORD")
    simnow_notes = [
        "上期技术 SimNow 官方仿真。本阶段交易通道不含 SimNow，这里只留可扩展的环境位。",
        "前置以 SimNow 官网最新通知为准，不写进仓库。",
    ]
    hist = root / "data" / "history_db" / "simnow.db"
    if hist.is_file():
        simnow_notes.append(
            "本机有 data/history_db/simnow.db。这只说明历史归档文件名，不代表仿真前置已接通。"
        )
    simnow = _entry(
        entry_id="simnow",
        name="Simnow 仿真",
        group="environment",
        platform="CTP",
        kind="sim",
        kind_label="仿真",
        status="ready",
        provenance="stub",
        summary="SimNow 仿真环境位。尚无独立 profile，不能当作当前行情通道。",
        default_enabled=False,
        toggle_enabled=True,
        config_example="deploy/config/simnow.toml.example",
        config_example_present=(root / "deploy" / "config" / "simnow.toml.example").is_file(),
        config_local="deploy/config/simnow.local.toml",
        config_local_present=(root / "deploy" / "config" / "simnow.local.toml").is_file(),
        fields=[
            _field("env_mode", "环境", value="sim", source="catalog", display="sim"),
            _field("broker_id", "BrokerID", placeholder="9999", source="placeholder"),
            _field(
                "md_front",
                "行情前置",
                placeholder="tcp://…（SimNow 行情前置）",
                source="placeholder",
            ),
            _field(
                "td_front",
                "交易前置",
                placeholder="tcp://…（SimNow 交易前置）",
                source="placeholder",
            ),
            _field(
                "user_id",
                "账号",
                secret=True,
                configured=simnow_user_ready,
                placeholder="MYSTABX_SIMNOW_USER",
                source="env_presence",
            ),
            _field(
                "password",
                "口令",
                secret=True,
                configured=simnow_pass_ready,
                placeholder="MYSTABX_SIMNOW_PASSWORD",
                source="env_presence",
            ),
        ],
        notes=simnow_notes,
    )

    live_wired = mode == "live" and local_present
    live_notes = [
        "实盘使用独立前置、凭证和会话，不能与仿真混用。",
        "浏览器开关不会切到实盘。要生效得改本地 profile 并重启 API。",
    ]
    if live_wired:
        live_notes.insert(0, "本地 hongyuan 配置的 env_mode 为 live。确认这是有意的实盘会话。")
        live_fields = [
            _field("env_mode", "环境", value="live", source="config", display="live"),
            _field(
                "broker_id",
                "BrokerID",
                value=public.get("broker_id", ""),
                placeholder="以期货公司通知为准",
                source="config" if public.get("broker_id") else "placeholder",
            ),
            _field(
                "md_front",
                "行情前置",
                value=public.get("md_front", ""),
                placeholder="tcp://…（实盘行情）",
                source="config" if public.get("md_front") else "placeholder",
            ),
            _field(
                "td_front",
                "交易前置",
                value=public.get("td_front", ""),
                placeholder="tcp://…（实盘交易）",
                source="config" if public.get("td_front") else "placeholder",
            ),
            _field(
                "user_id",
                "账号",
                secret=True,
                configured=user_mask != "未配置",
                display=user_mask,
                placeholder="实盘账号环境变量",
                source="env_presence",
            ),
            _field(
                "password",
                "口令",
                secret=True,
                configured=password_ready,
                display="已配置（不回传）" if password_ready else "未配置",
                placeholder="实盘口令环境变量",
                source="env_presence",
            ),
        ]
    else:
        live_fields = [
            _field("env_mode", "环境", placeholder="live", source="placeholder"),
            _field("broker_id", "BrokerID", placeholder="实盘 BrokerID", source="placeholder"),
            _field("md_front", "行情前置", placeholder="tcp://…（实盘行情）", source="placeholder"),
            _field("td_front", "交易前置", placeholder="tcp://…（实盘交易）", source="placeholder"),
            _field(
                "user_id",
                "账号",
                secret=True,
                configured=False,
                placeholder="独立实盘账号，勿复用仿真",
                source="placeholder",
            ),
            _field(
                "password",
                "口令",
                secret=True,
                configured=False,
                placeholder="独立实盘口令",
                source="placeholder",
            ),
        ]
    live = _entry(
        entry_id="hongyuan-live",
        name="宏源 CTP 实盘",
        group="environment",
        platform="CTP",
        kind="live",
        kind_label="实盘",
        status="wired" if live_wired else "planned",
        provenance="live" if live_wired else "stub",
        summary="实盘环境位。默认规划中；只有本地配置明确写成 live 才标已对接。",
        default_enabled=live_wired,
        toggle_enabled=live_wired,
        config_example=example_rel,
        config_example_present=example_present,
        config_local=local_rel if live_wired else "",
        config_local_present=live_wired,
        fields=live_fields,
        notes=live_notes,
    )

    other = _entry(
        entry_id="other-broker",
        name="其他经纪商 / 平台",
        group="environment",
        platform="CTP",
        kind="future",
        kind_label="预留",
        status="planned",
        provenance="stub",
        summary="目录按列表扩展。以后加别的期货公司或通道时追加一条，不必改页面结构。",
        default_enabled=False,
        toggle_enabled=False,
        fields=[
            _field("platform", "平台", placeholder="经纪商 / 柜台名", source="placeholder"),
            _field("md_front", "行情前置", placeholder="tcp://…:port", source="placeholder"),
            _field("td_front", "交易前置", placeholder="tcp://…:port", source="placeholder"),
            _field(
                "user_id",
                "账号",
                secret=True,
                configured=False,
                placeholder="独立环境变量，不入库",
                source="placeholder",
            ),
        ],
        notes=["规划中的扩展位。没有配置文件，开关关闭。"],
    )
    return [simnow, sim, live, other]


def _data_entries(root: Path, env: Mapping[str, str]) -> List[dict]:
    sources = _manifest_sources(root)
    rq_ready = _env_present(env, "MYSTABX_RQ_LICENSE", "MYSTABX_RQDATA_KEY", "RQDATAC_CONF")
    ts_ready = _env_present(env, "TUSHARE_TOKEN", "MYSTABX_TUSHARE_TOKEN")

    ricequant = _entry(
        entry_id="ricequant",
        name="米筐 Ricequant",
        group="data_source",
        platform="Ricequant",
        kind="vendor",
        kind_label="研究数据",
        status="ready",
        provenance="stub",
        summary="计划接入的研究数据源。本仓库没有米筐客户端。",
        default_enabled=False,
        toggle_enabled=True,
        fields=[
            _field(
                "endpoint",
                "接口",
                placeholder="https://www.ricequant.com",
                source="placeholder",
            ),
            _field(
                "token",
                "License",
                secret=True,
                configured=rq_ready,
                placeholder="MYSTABX_RQ_LICENSE 或 RQDATAC_CONF",
                source="env_presence",
            ),
        ],
        notes=[
            "可对接：目录已留，运行链路未接 rqdatac。",
            "许可证放环境变量或本机 rq 配置，不要写进 git。本页不发起外网请求。",
        ],
    )

    ak_wired = sources["akshare"]
    akshare = _entry(
        entry_id="akshare",
        name="AkShare",
        group="data_source",
        platform="AkShare",
        kind="vendor",
        kind_label="行情归档",
        status="wired" if ak_wired else "ready",
        provenance="live" if ak_wired else "stub",
        summary="公开行情库。已对接只表示数据清单里有 akshare 来源，不是在线拉数客户端。",
        default_enabled=ak_wired,
        toggle_enabled=True,
        fields=[
            _field(
                "endpoint",
                "文档",
                placeholder="https://akshare.akfamily.xyz",
                source="placeholder",
            ),
            _field(
                "token",
                "Token",
                value="不需要",
                display="不需要",
                source="catalog",
            ),
        ],
        notes=[
            (
                "data/manifest.json 开头抽样含 source=akshare，视为日线入库留下的来源标记。"
                if ak_wired
                else "未在 data/manifest.json 开头抽样中看到 akshare。"
            ),
            "没有 AkShare 拉取客户端。本页不请求外网。",
        ],
    )

    tushare = _entry(
        entry_id="tushare",
        name="Tushare",
        group="data_source",
        platform="Tushare",
        kind="vendor",
        kind_label="研究数据",
        status="ready",
        provenance="live" if sources["tushare"] else "stub",
        summary="可对接的研究数据源。仓库内没有 Tushare 客户端。",
        default_enabled=False,
        toggle_enabled=True,
        fields=[
            _field(
                "endpoint",
                "接口",
                placeholder="http://api.tushare.pro",
                source="placeholder",
            ),
            _field(
                "token",
                "Token",
                secret=True,
                configured=ts_ready,
                placeholder="TUSHARE_TOKEN 或 MYSTABX_TUSHARE_TOKEN",
                source="env_presence",
            ),
        ],
        notes=[
            "Token 只探测环境变量在不在，值不回传。",
            (
                "清单抽样里有 source=tushare，仍没有在线客户端。"
                if sources["tushare"]
                else "清单抽样里没有 tushare。"
            ),
        ],
    )

    other = _entry(
        entry_id="other-data",
        name="其他数据源",
        group="data_source",
        platform="扩展",
        kind="future",
        kind_label="预留",
        status="planned",
        provenance="stub",
        summary="Wind、交易所官网等以后按同一列表追加。",
        default_enabled=False,
        toggle_enabled=False,
        fields=[
            _field("endpoint", "接口", placeholder="https://…", source="placeholder"),
            _field(
                "token",
                "Token",
                secret=True,
                configured=False,
                placeholder="独立环境变量，不入库",
                source="placeholder",
            ),
        ],
        notes=["规划中。没有配置槽，开关关闭。"],
    )
    return [ricequant, akshare, tushare, other]


def build_catalog(
    root: Optional[Path] = None,
    env: Optional[Mapping[str, str]] = None,
) -> dict:
    root = root or ROOT
    envmap: Mapping[str, str] = os.environ if env is None else env
    return {
        "environments": _env_entries(root, envmap),
        "data_sources": _data_entries(root, envmap),
        "meta": {
            "impl": "python-settings-catalog",
            "read_only": True,
            "persists_toggles": False,
            "secrets": "never_returned",
            "generated_at": _now_shanghai(),
            "note": (
                "只探测配置文件是否存在、公开前置，以及环境变量有没有设。"
                "不回传口令、Token、AppID、认证码。"
                "页面上的启用开关只记在浏览器，不切换正在运行的柜台或数据进程。"
            ),
        },
    }


def response_for(
    which: str,
    root: Optional[Path] = None,
    env: Optional[Mapping[str, str]] = None,
) -> dict:
    cat = build_catalog(root, env)
    meta = cat["meta"]
    if which == "catalog":
        data = {
            "environments": cat["environments"],
            "data_sources": cat["data_sources"],
            "meta": meta,
        }
    elif which == "environments":
        data = {"environments": cat["environments"], "meta": meta}
    elif which == "data-sources":
        data = {"data_sources": cat["data_sources"], "meta": meta}
    else:
        return {
            "ok": False,
            "code": "bad_section",
            "message": "unknown settings section",
        }
    return {"ok": True, "data": data}


def _assert_safe(payload: dict, banned_substrings: Sequence[str]) -> None:
    blob = json.dumps(payload, ensure_ascii=False)

    def walk(obj: object) -> None:
        if isinstance(obj, dict):
            if obj.get("secret") is True and obj.get("value"):
                raise SystemExit("secret field leaked a value")
            for value in obj.values():
                walk(value)
        elif isinstance(obj, list):
            for value in obj:
                walk(value)

    walk(payload)
    for secret in banned_substrings:
        if secret and secret in blob:
            raise SystemExit("catalog contained a secret marker")


def _self_check() -> int:
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        cfg = root / "deploy" / "config"
        cfg.mkdir(parents=True)
        (cfg / "hongyuan.toml.example").write_text(
            "\n".join(
                [
                    'env_mode = "sim"',
                    'broker_id = "3070"',
                    'md_front = "tcp://203.0.113.10:32213"',
                    'td_front = "tcp://203.0.113.10:32205"',
                    'user_id = "${MYSTABX_CTP_USER}"',
                    'password = "${MYSTABX_CTP_PASSWORD}"',
                    'app_id = "${MYSTABX_CTP_APP_ID}"',
                    'auth_code = "${MYSTABX_CTP_AUTH_CODE}"',
                ]
            ),
            encoding="utf-8",
        )
        (cfg / "hongyuan.local.toml").write_text(
            "\n".join(
                [
                    'env_mode = "sim"',
                    'user_id = "acct998877"',
                    'password = "SUPERSECRET123"',
                    'app_id = "APPSECRET9988"',
                    'auth_code = "AUTHSECRET7766"',
                    'md_front = "tcp://203.0.113.20:32213"',
                ]
            ),
            encoding="utf-8",
        )
        (root / "data").mkdir()
        (root / "data" / "manifest.json").write_text(
            '{"files":[{"source": "akshare"}]}\n',
            encoding="utf-8",
        )
        env = {
            "MYSTABX_RQ_LICENSE": "RQTOKEN-DO-NOT-LEAK",
            "TUSHARE_TOKEN": "TSTOKEN-DO-NOT-LEAK",
            "MYSTABX_SIMNOW_PASSWORD": "SIMNOW-SECRET",
        }
        payload = response_for("catalog", root, env)
        _assert_safe(
            payload,
            (
                "SUPERSECRET123",
                "APPSECRET9988",
                "AUTHSECRET7766",
                "acct998877",
                "RQTOKEN-DO-NOT-LEAK",
                "TSTOKEN-DO-NOT-LEAK",
                "SIMNOW-SECRET",
            ),
        )
        envs = {item["id"]: item for item in payload["data"]["environments"]}
        if envs["hongyuan-sim"]["status"] != "wired":
            raise SystemExit("hongyuan sim should be wired")
        if envs["simnow"]["status"] != "ready":
            raise SystemExit("simnow should be ready")
        if envs["hongyuan-live"]["status"] != "planned":
            raise SystemExit("live should stay planned when env_mode=sim")
        if envs["other-broker"]["toggle_enabled"]:
            raise SystemExit("other broker toggle should be off")
        md = next(f for f in envs["hongyuan-sim"]["fields"] if f["key"] == "md_front")
        if md["value"] != "tcp://203.0.113.20:32213":
            raise SystemExit("local public front should override example")
        user = next(f for f in envs["hongyuan-sim"]["fields"] if f["key"] == "user_id")
        if user["display"] != "····77":
            raise SystemExit("user mask should keep only the last two characters")
        sources = {item["id"]: item for item in payload["data"]["data_sources"]}
        if sources["akshare"]["status"] != "wired":
            raise SystemExit("akshare manifest sample should mark wired")
        if sources["ricequant"]["status"] != "ready":
            raise SystemExit("ricequant should be ready")
        rq = next(f for f in sources["ricequant"]["fields"] if f["key"] == "token")
        if not rq["configured"] or rq["value"]:
            raise SystemExit("ricequant token presence leaked or was missed")
        if sources["tushare"]["status"] != "ready":
            raise SystemExit("tushare should be ready")
        if sources["other-data"]["status"] != "planned":
            raise SystemExit("other data source should be planned")

    live = response_for("catalog", ROOT, os.environ)
    _assert_safe(live, ())
    if not live["data"]["environments"] or not live["data"]["data_sources"]:
        raise SystemExit("repo catalog is empty")
    return 0


def main(argv: Sequence[str]) -> int:
    if len(argv) > 1 and argv[1] == "--self-check":
        return _self_check()
    which = argv[1] if len(argv) > 1 else "catalog"
    payload = response_for(which)
    json.dump(payload, sys.stdout, ensure_ascii=False)
    sys.stdout.write("\n")
    return 0 if payload.get("ok") else 2


if __name__ == "__main__":
    try:
        raise SystemExit(main(sys.argv))
    except SystemExit:
        raise
    except Exception:
        sys.stderr.write("settings_catalog failed\n")
        json.dump(
            {
                "ok": False,
                "code": "settings_catalog_failed",
                "message": "settings catalog failed",
            },
            sys.stdout,
            ensure_ascii=False,
        )
        sys.stdout.write("\n")
        raise SystemExit(1)
