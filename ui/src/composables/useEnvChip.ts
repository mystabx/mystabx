import { computed, onMounted, onUnmounted, ref } from "vue";
import { fetchHealth } from "../api/health";
import type { Tick, WsEnvelope } from "../api/types";

function normalizeTradingEnv(raw: string | undefined | null): "sim" | "live" | "" {
  const e = (raw || "").toLowerCase().trim();
  if (e === "sim" || e === "simulation" || e === "paper") return "sim";
  if (e === "live" || e === "prod" || e === "production" || e === "real") return "live";
  return "";
}

/** Env chip + CTP/md WebSocket for top bar. */
export function useEnvChip() {
  const cornInst = ref("c2705");
  const tick = ref<Tick | null>(null);
  const wsState = ref<"connecting" | "live" | "error">("connecting");
  const wsDetail = ref("连接中…");
  const mdMode = ref("");
  const feedEnv = ref("");

  let ws: WebSocket | null = null;
  let reconnectTimer: ReturnType<typeof setTimeout> | null = null;
  let intentionalClose = false;

  const mdSource = computed(() => {
    const s = (tick.value?.source || mdMode.value || "").toLowerCase();
    if (s === "ctp") return "ctp";
    if (s === "mock") return "mock";
    return s;
  });

  const envLabel = computed(() => {
    const fromFeed = normalizeTradingEnv(feedEnv.value);
    if (fromFeed) return fromFeed;
    if (mdSource.value === "mock") return "sim";
    return "—";
  });

  const envBadgeClass = computed(() => {
    if (wsState.value === "error") return "bad";
    if (envLabel.value === "live") return "live";
    if (envLabel.value === "sim") return "mock";
    return "";
  });

  const envBadgeText = computed(() => {
    if (wsState.value === "connecting") return "连接中";
    if (wsState.value === "error") return "中断";
    if (envLabel.value === "live") return "实盘";
    if (envLabel.value === "sim") return "仿真";
    return "SIM";
  });

  const mdSourceLabel = computed(() => {
    if (mdSource.value === "mock") return "mock";
    if (mdSource.value === "ctp") return "ctp";
    return mdSource.value || "";
  });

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
        if (body.env) feedEnv.value = body.env;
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
    const health = await fetchHealth();
    if (health?.ok) {
      if (health.md?.corn_main) cornInst.value = health.md.corn_main;
      if (health.md?.mode) mdMode.value = health.md.mode;
      if (health.env || health.md?.trading_env || health.md?.env_mode) {
        feedEnv.value = health.env || health.md?.trading_env || health.md?.env_mode || "";
      }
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

  return {
    cornInst,
    tick,
    wsState,
    wsDetail,
    envLabel,
    envBadgeClass,
    envBadgeText,
    mdSourceLabel,
  };
}
