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

type WsEnvelope = {
  type?: string;
  env?: string;
  seq?: number;
  data?: Tick & {
    ok?: boolean;
    mode?: string;
    note?: string;
    corn_main?: string;
    inst?: string | string[];
  };
};

const health = ref<Health | null>(null);
const status = ref<"loading" | "ok" | "error">("loading");
const detail = ref("");

const cornInst = ref("c2705");
const tick = ref<Tick | null>(null);
const wsState = ref<"connecting" | "live" | "error">("connecting");
const wsDetail = ref("连接中…");
const mdMode = ref<string>("");

let ws: WebSocket | null = null;
let reconnectTimer: ReturnType<typeof setTimeout> | null = null;
let intentionalClose = false;

const sourceLabel = computed(() => {
  const s = tick.value?.source || mdMode.value;
  if (s === "mock") return "模拟";
  if (s === "ctp") return "实盘";
  return s || "—";
});

function fmt(n: number | null | undefined): string {
  if (n === null || n === undefined || Number.isNaN(n)) return "—";
  return Number.isInteger(n) ? String(n) : n.toFixed(2);
}

function clearReconnect() {
  if (reconnectTimer) {
    clearTimeout(reconnectTimer);
    reconnectTimer = null;
  }
}

function connectWs(inst: string) {
  clearReconnect();
  intentionalClose = false;
  if (ws) {
    ws.close();
    ws = null;
  }
  wsState.value = "connecting";
  wsDetail.value = `订阅 ${inst}…`;
  const proto = location.protocol === "https:" ? "wss" : "ws";
  const url = `${proto}://${location.host}/ws/md?inst=${encodeURIComponent(inst)}`;
  ws = new WebSocket(url);

  ws.onopen = () => {
    wsDetail.value = "已连接，等待行情…";
  };

  ws.onmessage = (ev) => {
    try {
      const body = JSON.parse(String(ev.data)) as WsEnvelope;
      const type = body.type;
      const data = body.data || {};
      if (type === "hello") {
        if (data.mode) mdMode.value = data.mode;
        if (data.corn_main) cornInst.value = data.corn_main;
        wsDetail.value = data.note || data.mode || "已连接";
        return;
      }
      if (type === "tick") {
        tick.value = data as Tick;
        wsState.value = "live";
        if (data.source) mdMode.value = data.source;
        return;
      }
    } catch {
      wsState.value = "error";
      wsDetail.value = "消息解析失败";
    }
  };

  ws.onerror = () => {
    wsState.value = "error";
    wsDetail.value = "WebSocket 错误";
  };

  ws.onclose = () => {
    ws = null;
    if (intentionalClose) return;
    wsState.value = "error";
    wsDetail.value = "WebSocket 断开，重连中…";
    reconnectTimer = setTimeout(() => connectWs(cornInst.value), 1500);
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

  connectWs(cornInst.value);
});

onUnmounted(() => {
  intentionalClose = true;
  clearReconnect();
  if (ws) {
    ws.close();
    ws = null;
  }
});
</script>

<template>
  <main class="shell">
    <h1 class="brand">mystabx</h1>
    <p class="lede">本地开发栈：Vue 3 UI ↔ server_api（health + CTP 行情 WebSocket）</p>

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
            live: wsState === 'live',
            mock: sourceLabel === '模拟',
            bad: wsState === 'error',
          }"
        >
          {{ wsState === "live" ? sourceLabel : wsState === "connecting" ? "连接中" : "中断" }}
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
        <span class="label">WS</span>
        <span>{{ wsDetail }}</span>
      </div>
    </section>

    <p class="meta">
      开发代理：<code>/api</code> · <code>/ws</code> →
      <a href="http://127.0.0.1:8080/api/health">127.0.0.1:8080</a>
      · WS
      <code>/ws/md?inst={{ cornInst }}</code>
    </p>
  </main>
</template>
