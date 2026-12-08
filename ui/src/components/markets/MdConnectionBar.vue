<script setup lang="ts">
import { computed } from "vue";
import type { EnvLabel, MdConnState, MdSource } from "../../composables/useMdSocket";

const props = defineProps<{
  connState: MdConnState;
  mdSource: MdSource;
  envLabel: EnvLabel;
  subscribedCount: number;
  lastTickAt: number | null;
  mdNote: string;
  noteDismissed: boolean;
  stale: boolean;
}>();

const emit = defineEmits<{
  reconnect: [];
  "dismiss-note": [];
}>();

const stateMeta = computed(() => {
  switch (props.connState) {
    case "connecting":
      return { label: "连接中", cls: "is-connecting", dot: "dot-connecting" };
    case "open":
      return { label: "已连接", cls: "is-open", dot: "dot-open" };
    case "reconnecting":
      return { label: "重连中…", cls: "is-reconnecting", dot: "dot-reconnect" };
    case "error":
      return { label: "行情服务不可用", cls: "is-error", dot: "dot-error" };
    default:
      return { label: "未连接", cls: "is-idle", dot: "dot-idle" };
  }
});

const envText = computed(() => {
  if (props.envLabel === "live") return "实盘";
  if (props.envLabel === "sim") return "仿真";
  return "—";
});

const sourceText = computed(() => props.mdSource || "—");

const lastTickText = computed(() => {
  if (!props.lastTickAt) return "—";
  const d = new Date(props.lastTickAt);
  return d.toLocaleTimeString("zh-CN", { hour12: false });
});

const showMockNote = computed(
  () =>
    !props.noteDismissed &&
    props.mdSource === "mock" &&
    Boolean(props.mdNote),
);

const actionLabel = computed(() =>
  props.connState === "error" ? "重试" : "重连",
);
</script>

<template>
  <div class="md-bar" :class="[stateMeta.cls, { 'is-stale': stale }]">
    <div class="md-bar-main">
      <span class="md-state" :title="mdNote || stateMeta.label">
        <span class="md-dot" :class="stateMeta.dot" aria-hidden="true" />
        <span class="md-state-label">{{ stateMeta.label }}</span>
      </span>

      <span class="md-sep" aria-hidden="true" />

      <span class="md-badge source">来源 {{ sourceText }}</span>
      <span
        class="md-badge env"
        :class="{ live: envLabel === 'live', sim: envLabel === 'sim' }"
      >
        {{ envText }}
      </span>

      <span class="md-meta">订阅 {{ subscribedCount }} 个</span>
      <span class="md-meta">最近 {{ lastTickText }}</span>

      <button type="button" class="md-reconnect" @click="emit('reconnect')">
        {{ actionLabel }}
      </button>
    </div>

    <div v-if="showMockNote" class="md-note" role="status">
      <span>当前为 mock 行情：{{ mdNote }}</span>
      <button type="button" class="md-note-close" @click="emit('dismiss-note')">
        关闭
      </button>
    </div>

    <p v-else-if="connState === 'error'" class="md-hint" role="alert">
      请检查本机栈是否已启动（如 <code>./start.sh</code>，API
      <code>8080</code>）。
    </p>
  </div>
</template>

<style scoped>
.md-bar {
  border: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  border-radius: var(--r-sm);
  background: color-mix(in srgb, var(--surface) 92%, var(--sunken));
  padding: 4px 10px;
  display: grid;
  gap: 4px;
  flex-shrink: 0;
}

.md-bar-main {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px 8px;
  font-size: 12px;
  color: var(--ink-2);
}

.md-state {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  font-weight: 650;
  color: var(--ink);
}

.md-dot {
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background: var(--faint);
}

.dot-connecting {
  background: var(--warn);
  animation: md-pulse 1.1s ease-in-out infinite;
}

.dot-open {
  background: var(--up);
}

.dot-reconnect {
  background: var(--warn);
  animation: md-pulse 0.9s ease-in-out infinite;
}

.dot-error {
  background: var(--down);
}

.dot-idle {
  background: var(--faint);
}

.md-sep {
  width: 1px;
  height: 12px;
  background: var(--rule);
}

.md-badge {
  display: inline-flex;
  align-items: center;
  padding: 2px 7px;
  border-radius: 999px;
  border: 1px solid var(--rule);
  background: var(--surface-2);
  font-size: 11.5px;
  font-weight: 600;
  letter-spacing: 0.01em;
}

.md-badge.env.sim {
  background: var(--warn-soft);
  border-color: color-mix(in srgb, var(--warn) 35%, var(--rule));
  color: var(--warn);
}

.md-badge.env.live {
  background: var(--down-soft);
  border-color: color-mix(in srgb, var(--down) 35%, var(--rule));
  color: var(--down);
}

.md-meta {
  color: var(--muted);
  font-variant-numeric: tabular-nums;
}

.md-reconnect {
  margin-left: auto;
  border: 1px solid var(--rule);
  background: var(--surface);
  color: var(--ink);
  border-radius: var(--r-sm);
  padding: 3px 10px;
  font-size: 12px;
  font-weight: 600;
  cursor: pointer;
}

.md-reconnect:hover {
  border-color: var(--rule-strong);
  background: var(--surface-2);
}

.md-note,
.md-hint {
  margin: 0;
  font-size: 12px;
  color: var(--warn);
  display: flex;
  align-items: center;
  gap: 8px;
  justify-content: space-between;
}

.md-hint code {
  font-family: var(--font-code);
  font-size: 11.5px;
  background: var(--code-bg);
  padding: 0 4px;
  border-radius: 3px;
}

.md-note-close {
  border: none;
  background: transparent;
  color: var(--muted);
  cursor: pointer;
  font-size: 12px;
  text-decoration: underline;
}

.is-error .md-state-label {
  color: var(--down);
}

.is-reconnecting .md-state-label {
  color: var(--warn);
}

@keyframes md-pulse {
  0%,
  100% {
    opacity: 1;
  }
  50% {
    opacity: 0.35;
  }
}
</style>
