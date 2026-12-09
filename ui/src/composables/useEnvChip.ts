import { computed, onMounted, onUnmounted, ref } from "vue";
import { fetchHealth } from "../api/health";
import type { Tick, WsEnvelope } from "../api/types";
import { hubSubscribe } from "./market/mdFeedHub";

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

  let sub: ReturnType<typeof hubSubscribe> | null = null;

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

  function onHubMessage(body: WsEnvelope) {
    const type = body.type;
    const data = body.data || {};
    if (body.env) feedEnv.value = body.env;
    if (type === "hello") {
      if (data.mode) mdMode.value = String(data.mode);
      if (data.corn_main) cornInst.value = String(data.corn_main);
      wsState.value = "connecting";
      wsDetail.value = data.note || data.mode || "已连接";
      return;
    }
    if (type === "tick") {
      const quote = data as Tick;
      const want = cornInst.value.toLowerCase();
      if (quote.inst && quote.inst.toLowerCase() !== want) return;
      tick.value = quote;
      wsState.value = "live";
      if (quote.source) mdMode.value = quote.source;
    }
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
    sub = hubSubscribe([cornInst.value], {
      onStatus(state) {
        if (state === "error") {
          wsState.value = "error";
          wsDetail.value = "行情服务不可用";
        } else if (state === "reconnecting") {
          wsState.value = "error";
          wsDetail.value = "WebSocket 断开，重连中…";
        } else if (state === "connecting") {
          wsState.value = "connecting";
          wsDetail.value = `订阅 ${cornInst.value}…`;
        }
      },
      onMessage: onHubMessage,
    });
  });

  onUnmounted(() => {
    sub?.close();
    sub = null;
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
