<script setup lang="ts">
import { computed, onMounted, ref } from "vue";
import { useRoute } from "vue-router";
import { fetchHealth } from "../../../api/health";
import {
  fetchSettingsSection,
  runtimeChip,
  type RuntimeChip,
  type SettingsEntry,
  type SettingsMeta,
  type SettingsSection,
} from "../../../api/settingsCatalog";
import type { Health } from "../../../api/types";
import StatusChip from "../../../components/base/StatusChip.vue";

const PREF_KEY = "mystabx.settings.enabled.v1";

const route = useRoute();
const section = computed<SettingsSection>(() =>
  route.meta.settingsSection === "data_sources" ? "data_sources" : "environments",
);

const loading = ref(true);
const entries = ref<SettingsEntry[]>([]);
const meta = ref<SettingsMeta | null>(null);
const fromFallback = ref(false);
const health = ref<Health | null>(null);
const healthLoaded = ref(false);
const enabled = ref<Record<string, boolean>>({});
const toast = ref("");
let toastTimer: ReturnType<typeof setTimeout> | null = null;

const lead = computed(() =>
  section.value === "environments"
    ? "交易与行情环境。当前登记 Simnow 仿真、宏源 CTP 仿真；实盘和其他经纪商按同一列表扩展。"
    : "研究与行情数据源。米筐、AkShare、Tushare 按对接状态列出；Token 只显示有没有配置。",
);

const chips = computed(() => {
  const map: Record<string, RuntimeChip | null> = {};
  for (const entry of entries.value) {
    map[entry.id] = runtimeChip(entry, health.value, healthLoaded.value);
  }
  return map;
});

const legend = [
  { tone: "ok" as const, label: "已对接", text: "已有模板、代码路径或数据清单" },
  { tone: "accent" as const, label: "可对接", text: "目录已留，客户端或 profile 还没接上" },
  { tone: "neutral" as const, label: "规划中", text: "架构预留，没有配置槽" },
];

function readPrefs(): Record<string, boolean> {
  try {
    const raw = localStorage.getItem(PREF_KEY);
    if (!raw) return {};
    const parsed = JSON.parse(raw) as unknown;
    if (!parsed || typeof parsed !== "object") return {};
    const out: Record<string, boolean> = {};
    for (const [key, value] of Object.entries(parsed)) {
      if (typeof value === "boolean") out[key] = value;
    }
    return out;
  } catch {
    return {};
  }
}

function isOn(entry: SettingsEntry): boolean {
  const stored = enabled.value[entry.id];
  return stored == null ? entry.default_enabled : stored;
}

function statusTone(entry: SettingsEntry): "ok" | "accent" | "neutral" {
  if (entry.status === "wired") return "ok";
  if (entry.status === "ready") return "accent";
  return "neutral";
}

function fieldText(field: SettingsEntry["fields"][number]): string {
  if (field.secret) return field.display || (field.configured ? "已配置（不回传）" : "未配置");
  if (field.display) return field.display;
  if (field.value) return field.value;
  return "";
}

function showToast(text: string) {
  toast.value = text;
  if (toastTimer) clearTimeout(toastTimer);
  toastTimer = setTimeout(() => {
    toast.value = "";
  }, 2200);
}

function onToggle(entry: SettingsEntry) {
  if (!entry.toggle_enabled) return;
  const next = !isOn(entry);
  enabled.value = { ...enabled.value, [entry.id]: next };
  localStorage.setItem(PREF_KEY, JSON.stringify(enabled.value));
  showToast(next ? "已在本机记为启用" : "已在本机记为停用");
}

function configLine(entry: SettingsEntry): string {
  const parts: string[] = [];
  if (entry.config_example) {
    parts.push(
      entry.config_example_present
        ? `模板 ${entry.config_example}`
        : `模板未提供（${entry.config_example}）`,
    );
  }
  if (entry.config_local) {
    parts.push(
      entry.config_local_present ? `本地 ${entry.config_local} 已在` : `本地 ${entry.config_local} 未找到`,
    );
  }
  parts.push(entry.provenance === "live" ? "实况探测" : "占位");
  return parts.join(" · ");
}

onMounted(async () => {
  enabled.value = readPrefs();
  const current = section.value;
  const catalogPromise = fetchSettingsSection(current);
  const healthPromise =
    current === "environments" ? fetchHealth() : Promise.resolve(null);
  const [catalog, healthBody] = await Promise.all([catalogPromise, healthPromise]);
  if (section.value !== current) return;
  entries.value = catalog.entries;
  meta.value = catalog.meta;
  fromFallback.value = catalog.fromFallback;
  health.value = healthBody;
  healthLoaded.value = current === "environments";
  loading.value = false;
});
</script>

<template>
  <section class="set-section" :aria-label="section === 'environments' ? '环境管理' : '数据配置'">
    <p class="set-lead">{{ lead }}</p>

    <p v-if="fromFallback" class="set-banner" role="status">
      目录接口不可用，当前显示内置占位。口令与 Token 不会出现在页面上。
    </p>

    <ul class="set-legend">
      <li v-for="item in legend" :key="item.label">
        <StatusChip :label="item.label" :tone="item.tone" />
        <span>{{ item.text }}</span>
      </li>
    </ul>

    <div v-if="loading" class="set-list" aria-hidden="true">
      <div v-for="n in 3" :key="n" class="set-card is-skeleton"></div>
    </div>

    <div v-else class="set-list">
      <article v-for="entry in entries" :key="entry.id" class="set-card">
        <header class="set-card-top">
          <div class="set-card-name">
            <h2>{{ entry.name }}</h2>
            <p class="set-card-meta">
              <span>{{ entry.platform }}</span>
              <span class="dot">·</span>
              <span>{{ entry.kind_label }}</span>
            </p>
          </div>
          <div class="set-card-flags">
            <StatusChip :label="entry.status_label" :tone="statusTone(entry)" />
            <StatusChip
              v-if="chips[entry.id]"
              :label="chips[entry.id]!.label"
              :tone="chips[entry.id]!.tone"
            />
            <button
              type="button"
              class="set-switch"
              role="switch"
              :aria-checked="isOn(entry)"
              :aria-label="`${entry.name} 本机启用`"
              :disabled="!entry.toggle_enabled"
              :title="entry.toggle_enabled ? '只记在这台浏览器，不改正在运行的进程' : '规划中，不能启用'"
              @click="onToggle(entry)"
            >
              <span class="set-switch-label">{{ isOn(entry) ? "启用" : "停用" }}</span>
              <span class="set-switch-track" :class="{ on: isOn(entry) }" aria-hidden="true">
                <span class="set-switch-knob"></span>
              </span>
            </button>
          </div>
        </header>

        <p class="set-summary">{{ entry.summary }}</p>

        <dl v-if="entry.fields.length" class="set-fields">
          <div v-for="field in entry.fields" :key="field.key">
            <dt>{{ field.label }}</dt>
            <dd :class="{ secret: field.secret, empty: !fieldText(field) }">
              <template v-if="fieldText(field)">{{ fieldText(field) }}</template>
              <template v-else>{{ field.placeholder || "—" }}</template>
            </dd>
          </div>
        </dl>

        <p class="set-config">{{ configLine(entry) }}</p>
        <ul v-if="entry.notes.length" class="set-notes">
          <li v-for="(note, i) in entry.notes" :key="i">{{ note }}</li>
        </ul>
      </article>
    </div>

    <p v-if="meta" class="set-footnote">{{ meta.note }}</p>
    <p v-if="toast" class="set-toast" role="status">{{ toast }}</p>
  </section>
</template>

<style scoped>
.set-section {
  display: flex;
  flex-direction: column;
  gap: 8px;
  min-height: 0;
}

.set-lead,
.set-footnote,
.set-summary,
.set-config,
.set-notes {
  margin: 0;
}

.set-lead,
.set-footnote {
  color: var(--muted);
  font-size: 12px;
  line-height: 1.45;
}

.set-banner {
  margin: 0;
  padding: 6px 8px;
  border: 1px solid color-mix(in srgb, var(--warn) 45%, var(--rule));
  background: var(--warn-soft);
  color: var(--ink);
  font-size: 12px;
}

.set-legend {
  list-style: none;
  display: flex;
  flex-wrap: wrap;
  gap: 8px 14px;
  margin: 0;
  padding: 0;
  color: var(--muted);
  font-size: 11.5px;
}

.set-legend li {
  display: flex;
  align-items: center;
  gap: 6px;
}

.set-list {
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.set-card {
  border: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  border-radius: var(--r-sm);
  background: color-mix(in srgb, var(--surface) 92%, var(--sunken));
  padding: 8px 10px 9px;
}

.set-card.is-skeleton {
  height: 92px;
  background: var(--sunken);
}

.set-card-top {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 10px;
}

.set-card-name h2 {
  margin: 0;
  font-size: 13.5px;
  font-weight: 700;
}

.set-card-meta {
  margin: 2px 0 0;
  color: var(--faint);
  font-size: 11px;
  font-family: var(--font-code);
}

.dot {
  margin: 0 4px;
}

.set-card-flags {
  display: flex;
  flex-wrap: wrap;
  justify-content: flex-end;
  align-items: center;
  gap: 6px;
}

.set-summary {
  margin-top: 6px;
  font-size: 12px;
  color: var(--ink-2);
  line-height: 1.4;
}

.set-fields {
  margin: 8px 0 0;
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 4px 18px;
}

.set-fields > div {
  display: grid;
  grid-template-columns: 64px minmax(0, 1fr);
  gap: 6px;
  align-items: baseline;
  min-width: 0;
}

.set-fields dt {
  color: var(--muted);
  font-size: 11.5px;
}

.set-fields dd {
  margin: 0;
  font-size: 12px;
  font-family: var(--font-code);
  color: var(--ink);
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.set-fields dd.secret {
  font-family: var(--font-ui);
}

.set-fields dd.empty {
  color: var(--faint);
  font-family: var(--font-ui);
}

.set-config {
  margin-top: 8px;
  color: var(--faint);
  font-size: 11px;
  font-family: var(--font-code);
}

.set-notes {
  margin-top: 4px;
  padding-left: 16px;
  color: var(--muted);
  font-size: 11.5px;
  line-height: 1.45;
}

.set-switch {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  height: 22px;
  padding: 0 2px 0 6px;
  border: 0;
  background: transparent;
  color: var(--ink-2);
  font-size: 11.5px;
  font-weight: 650;
  cursor: pointer;
}

.set-switch:disabled {
  cursor: not-allowed;
  opacity: 0.45;
}

.set-switch-track {
  width: 28px;
  height: 16px;
  border-radius: 99px;
  border: 1px solid var(--rule);
  background: var(--sunken);
  position: relative;
}

.set-switch-track.on {
  background: var(--accent);
  border-color: var(--accent);
}

.set-switch-knob {
  position: absolute;
  top: 1px;
  left: 1px;
  width: 12px;
  height: 12px;
  border-radius: 50%;
  background: var(--surface);
}

.set-switch-track.on .set-switch-knob {
  left: 13px;
}

.set-toast {
  position: sticky;
  bottom: 8px;
  align-self: flex-start;
  margin: 0;
  padding: 4px 8px;
  border-radius: var(--r-sm);
  background: var(--ink);
  color: var(--bg);
  font-size: 12px;
}

@media (max-width: 820px) {
  .set-card-top,
  .set-fields {
    display: flex;
    flex-direction: column;
  }

  .set-fields > div {
    grid-template-columns: 72px minmax(0, 1fr);
  }

  .set-card-flags {
    justify-content: flex-start;
  }
}
</style>
