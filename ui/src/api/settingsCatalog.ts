import type { Health } from "./types";

export type SettingsStatus = "wired" | "ready" | "planned";
export type SettingsProvenance = "live" | "stub";

export type SettingsField = {
  key: string;
  label: string;
  value: string;
  placeholder: string;
  secret: boolean;
  display: string;
  source: string;
  configured?: boolean;
};

export type SettingsEntry = {
  id: string;
  name: string;
  group: "environment" | "data_source";
  platform: string;
  kind: string;
  kind_label: string;
  status: SettingsStatus;
  status_label: string;
  provenance: SettingsProvenance;
  summary: string;
  default_enabled: boolean;
  toggle_enabled: boolean;
  writable: boolean;
  fields: SettingsField[];
  notes: string[];
  config_example: string;
  config_example_present: boolean;
  config_local: string;
  config_local_present: boolean;
};

export type SettingsMeta = {
  impl: string;
  read_only: boolean;
  persists_toggles: boolean;
  secrets: string;
  generated_at?: string;
  note: string;
};

export type SettingsSection = "environments" | "data_sources";

type SectionPayload = {
  environments?: SettingsEntry[];
  data_sources?: SettingsEntry[];
  meta?: SettingsMeta;
};

const FALLBACK_META: SettingsMeta = {
  impl: "ui-fallback",
  read_only: true,
  persists_toggles: false,
  secrets: "never_returned",
  note: "目录接口不可用，下面是内置占位。开发页会优先走 Vite 上的设置目录；旧的 8080 进程没有这条路由时也会落到这里。",
};

function placeholderEntry(
  partial: Pick<SettingsEntry, "id" | "name" | "group" | "platform" | "kind" | "kind_label" | "status" | "summary"> &
    Partial<SettingsEntry>,
): SettingsEntry {
  const status = partial.status;
  const label = status === "wired" ? "已对接" : status === "ready" ? "可对接" : "规划中";
  return {
    provenance: "stub",
    default_enabled: false,
    toggle_enabled: status !== "planned",
    writable: false,
    fields: [],
    notes: ["占位目录，尚未读到本机配置。"],
    config_example: "",
    config_example_present: false,
    config_local: "",
    config_local_present: false,
    ...partial,
    status_label: partial.status_label || label,
  };
}

/** Same ids as api/settings_catalog.py, used only when the catalog request fails. */
export const FALLBACK_ENTRIES: Record<SettingsSection, SettingsEntry[]> = {
  environments: [
    placeholderEntry({
      id: "simnow",
      name: "Simnow 仿真",
      group: "environment",
      platform: "CTP",
      kind: "sim",
      kind_label: "仿真",
      status: "ready",
      summary: "SimNow 仿真环境位。",
    }),
    placeholderEntry({
      id: "hongyuan-sim",
      name: "宏源 CTP 仿真",
      group: "environment",
      platform: "CTP",
      kind: "sim",
      kind_label: "仿真",
      status: "wired",
      summary: "宏源期货 CTP 仿真。",
      default_enabled: true,
    }),
    placeholderEntry({
      id: "hongyuan-live",
      name: "宏源 CTP 实盘",
      group: "environment",
      platform: "CTP",
      kind: "live",
      kind_label: "实盘",
      status: "planned",
      summary: "实盘环境位。",
      toggle_enabled: false,
    }),
    placeholderEntry({
      id: "other-broker",
      name: "其他经纪商 / 平台",
      group: "environment",
      platform: "CTP",
      kind: "future",
      kind_label: "预留",
      status: "planned",
      summary: "按列表扩展的经纪商位。",
      toggle_enabled: false,
    }),
  ],
  data_sources: [
    placeholderEntry({
      id: "ricequant",
      name: "米筐 Ricequant",
      group: "data_source",
      platform: "Ricequant",
      kind: "vendor",
      kind_label: "研究数据",
      status: "ready",
      summary: "计划接入的研究数据源。",
    }),
    placeholderEntry({
      id: "akshare",
      name: "AkShare",
      group: "data_source",
      platform: "AkShare",
      kind: "vendor",
      kind_label: "行情归档",
      status: "ready",
      summary: "公开行情库。",
    }),
    placeholderEntry({
      id: "tushare",
      name: "Tushare",
      group: "data_source",
      platform: "Tushare",
      kind: "vendor",
      kind_label: "研究数据",
      status: "ready",
      summary: "可对接的研究数据源。",
    }),
    placeholderEntry({
      id: "other-data",
      name: "其他数据源",
      group: "data_source",
      platform: "扩展",
      kind: "future",
      kind_label: "预留",
      status: "planned",
      summary: "以后按同一列表追加。",
      toggle_enabled: false,
    }),
  ],
};

export async function fetchSettingsSection(section: SettingsSection): Promise<{
  entries: SettingsEntry[];
  meta: SettingsMeta;
  fromFallback: boolean;
}> {
  const path = section === "environments" ? "/api/settings/environments" : "/api/settings/data-sources";
  const key = section === "environments" ? "environments" : "data_sources";
  try {
    const res = await fetch(path, { cache: "no-store" });
    const body = (await res.json()) as { ok?: boolean; data?: SectionPayload };
    const entries = body.data?.[key];
    const meta = body.data?.meta;
    if (!res.ok || !body.ok || !entries || !meta) {
      return { entries: FALLBACK_ENTRIES[section], meta: FALLBACK_META, fromFallback: true };
    }
    return { entries, meta, fromFallback: false };
  } catch {
    return { entries: FALLBACK_ENTRIES[section], meta: FALLBACK_META, fromFallback: true };
  }
}

export type RuntimeChip = { label: string; tone: "neutral" | "ok" | "warn" | "danger" | "accent" };

/** Overlay /api/health onto environment cards. Data sources do not use the CTP channel. */
export function runtimeChip(entry: SettingsEntry, health: Health | null, healthLoaded: boolean): RuntimeChip | null {
  if (entry.group !== "environment") {
    if (entry.id === "akshare" && entry.provenance === "live") {
      return { label: "清单可见", tone: "ok" };
    }
    return null;
  }
  if (!healthLoaded) return null;
  if (!health) return { label: "健康检查不可用", tone: "warn" };
  const mode = health.md?.mode || "";
  const env = (health.env || health.md?.trading_env || "").toLowerCase();
  if (entry.id === "hongyuan-sim") {
    if (mode === "ctp" && env !== "live") return { label: "行情 CTP · 仿真", tone: "ok" };
    if (mode === "mock") return { label: "行情 mock", tone: "warn" };
    if (mode === "ctp" && env === "live") return { label: "当前通道为实盘", tone: "danger" };
  }
  if (entry.id === "hongyuan-live") {
    if (mode === "ctp" && env === "live") return { label: "行情 CTP · 实盘", tone: "danger" };
    return { label: "未作为行情通道", tone: "neutral" };
  }
  if (entry.id === "simnow" || entry.id === "other-broker") {
    return { label: "未作为行情通道", tone: "neutral" };
  }
  return null;
}
