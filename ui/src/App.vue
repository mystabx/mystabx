<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from "vue";

type Health = {
  ok?: boolean;
  service?: string;
  impl?: string;
  version?: string;
  env?: string;
  note?: string;
  error?: string;
  md?: {
    mode?: string;
    note?: string;
    corn_main?: string;
  };
};

type Tick = {
  inst?: string;
  last?: number | null;
  bid1?: number | null;
  ask1?: number | null;
  vol?: number | null;
  ts?: string;
  source?: string;
  seq?: number;
};

const health = ref<Health | null>(null);
const status = ref<"loading" | "ok" | "error">("loading");
const detail = ref("");

const cornInst = ref("c2705");
const tick = ref<Tick | null>(null);
const sseState = ref<"connecting" | "live" | "error">("connecting");
const sseDetail = ref("连接中…");
const mdMode = ref<string>("");

let es: EventSource | null = null;

const sourceLabel = computed(() => {
  const s = tick.value?.source || mdMode.value;
  if (s === "mock") return "模拟";
  if (s === "ctp") return "CTP";
  return s || "—";
});

function fmt(n: number | null | undefined): string {
  if (n === null || n === undefined || Number.isNaN(n)) return "—";
  return Number.isInteger(n) ? String(n) : n.toFixed(2);
}

function connectSse(inst: string) {
  if (es) {
    es.close();
    es = null;
  }
  sseState.value = "connecting";
  sseDetail.value = `订阅 ${inst}…`;
  const url = `/api/md/sse?inst=${encodeURIComponent(inst)}`;
  es = new EventSource(url);

  es.addEventListener("hello", (ev) => {
    try {
      const body = JSON.parse((ev as MessageEvent).data) as {
        mode?: string;
        note?: string;
        corn_main?: string;
      };
      if (body.mode) mdMode.value = body.mode;
      if (body.corn_main) cornInst.value = body.corn_main;
      sseDetail.value = body.note || body.mode || "已连接";
    } catch {
      /* ignore */
    }
  });

  es.addEventListener("tick", (ev) => {
    try {
      const body = JSON.parse((ev as MessageEvent).data) as Tick;
      tick.value = body;
      sseState.value = "live";
      if (body.source) mdMode.value = body.source;
    } catch {
      sseState.value = "error";
      sseDetail.value = "tick 解析失败";
    }
  });

  es.onerror = () => {
    sseState.value = "error";
    sseDetail.value = "SSE 断开，浏览器将自动重连";
  };
}

onMounted(async () => {
  try {
    const res = await fetch("/api/health");
    const body = (await res.json()) as Health;
    health.value = body;
    if (res.ok && body.ok) {
      status.value = "ok";
      detail.value = `${body.service ?? "api"} · ${body.impl ?? "?"} · ${body.version ?? "?"}`;
      if (body.md?.corn_main) {
        cornInst.value = body.md.corn_main;
      }
      if (body.md?.mode) {
        mdMode.value = body.md.mode;
      }
    } else {
      status.value = "error";
      detail.value = body.error ?? `HTTP ${res.status}`;
    }
  } catch (err) {
    status.value = "error";
    detail.value = err instanceof Error ? err.message : String(err);
  }

  connectSse(cornInst.value);
});

onUnmounted(() => {
  if (es) {
    es.close();
    es = null;
  }
});
</script>

<template>
  <main class="shell">
    <h1 class="brand">mystabx</h1>
    <p class="lede">本地开发栈：Vue 3 UI ↔ API（health + CTP 行情 SSE）</p>

    <section class="panel" aria-live="polite">
      <div class="row">
        <span class="label">API</span>
        <span class="value" :class="status === 'ok' ? 'ok' : status === 'error' ? 'bad' : ''">
          {{ status === "loading" ? "检查中…" : status === "ok" ? "健康" : "不可用" }}
        </span>
      </div>
      <div class="row" v-if="health?.env">
        <span class="label">环境</span>
        <span>{{ health.env }}</span>
      </div>
      <div class="row" v-if="detail">
        <span class="label">详情</span>
        <span>{{ detail }}</span>
      </div>
    </section>

    <section class="panel md-card" aria-live="polite">
      <header class="md-head">
        <h2 class="md-title">CTP 行情推送</h2>
        <span
          class="badge"
          :class="{
            live: sseState === 'live',
            mock: sourceLabel === '模拟',
            bad: sseState === 'error',
          }"
        >
          {{ sseState === "live" ? sourceLabel : sseState === "connecting" ? "连接中" : "中断" }}
        </span>
      </header>
      <p class="md-sub">
        玉米主力 <code>{{ cornInst }}</code>
        <span class="muted">（可改：deploy/config/md.toml）</span>
      </p>

      <div class="quotes">
        <div class="q">
          <span class="q-label">最新</span>
          <span class="q-val">{{ fmt(tick?.last) }}</span>
        </div>
        <div class="q">
          <span class="q-label">买一</span>
          <span class="q-val bid">{{ fmt(tick?.bid1) }}</span>
        </div>
        <div class="q">
          <span class="q-label">卖一</span>
          <span class="q-val ask">{{ fmt(tick?.ask1) }}</span>
        </div>
        <div class="q">
          <span class="q-label">成交量</span>
          <span class="q-val">{{ fmt(tick?.vol) }}</span>
        </div>
      </div>

      <div class="row">
        <span class="label">时间</span>
        <span class="mono">{{ tick?.ts || "—" }}</span>
      </div>
      <div class="row">
        <span class="label">SSE</span>
        <span>{{ sseDetail }}</span>
      </div>
    </section>

    <p class="meta">
      开发代理：<code>/api</code> →
      <a href="http://127.0.0.1:8080/api/health">127.0.0.1:8080</a>
      · SSE
      <code>/api/md/sse?inst={{ cornInst }}</code>
    </p>
  </main>
</template>
