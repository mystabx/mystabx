import { computed, onUnmounted, ref, shallowRef, watch, type Ref } from "vue";
import type { Tick, WsEnvelope } from "../api/types";
import { normalizeInstCode } from "../data/instruments.stub";

export type MdConnState =
  | "idle"
  | "connecting"
  | "open"
  | "reconnecting"
  | "error";

export type MdSource = "mock" | "ctp" | "";

export type EnvLabel = "sim" | "live" | "—";

const RECONNECT_MS = 1500;
const MAX_RETRIES_BEFORE_ERROR = 5;
const TAPE_CAP = 100;

export function normalizeTradingEnv(raw: string | undefined | null): "sim" | "live" | "" {
  const e = (raw || "").toLowerCase().trim();
  if (e === "sim" || e === "simulation" || e === "paper") return "sim";
  if (e === "live" || e === "prod" || e === "production" || e === "real") return "live";
  return "";
}

function buildInstQuery(instruments: string[]): string {
  const seen = new Set<string>();
  const parts: string[] = [];
  for (const raw of instruments) {
    const code = normalizeInstCode(raw);
    if (!code) continue;
    const key = code.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);
    parts.push(code);
  }
  return parts.join(",");
}

export type UseMdSocketOptions = {
  instruments: Ref<string[]>;
  selectedInst: Ref<string>;
};

export function useMdSocket(opts: UseMdSocketOptions) {
  const connState = ref<MdConnState>("idle");
  const retryCount = ref(0);
  const mdSource = ref<MdSource>("");
  const feedEnv = ref("");
  const mdNote = ref("");
  const cornMain = ref("");
  const lastTickAt = ref<number | null>(null);
  const quotes = shallowRef<Record<string, Tick>>({});
  const tickTape = ref<Tick[]>([]);
  const tapePaused = ref(false);
  const stale = ref(false);
  const noteDismissed = ref(false);

  let ws: WebSocket | null = null;
  let reconnectTimer: ReturnType<typeof setTimeout> | null = null;
  let intentionalClose = false;
  let connectGeneration = 0;
  let activeInstKey = "";
  let pausedBuffer: Tick[] = [];

  const envLabel = computed<EnvLabel>(() => {
    const fromFeed = normalizeTradingEnv(feedEnv.value);
    if (fromFeed) return fromFeed;
    if (mdSource.value === "mock") return "sim";
    return "—";
  });

  const subscribedCount = computed(() => {
    const q = buildInstQuery(opts.instruments.value);
    return q ? q.split(",").length : 0;
  });

  function clearReconnect() {
    if (reconnectTimer) {
      clearTimeout(reconnectTimer);
      reconnectTimer = null;
    }
  }

  function setQuote(tick: Tick) {
    const inst = normalizeInstCode(tick.inst || "");
    if (!inst) return;
    const next = { ...quotes.value, [inst.toLowerCase()]: { ...tick, inst } };
    quotes.value = next;
  }

  function pushTape(tick: Tick) {
    const selected = normalizeInstCode(opts.selectedInst.value).toLowerCase();
    const inst = normalizeInstCode(tick.inst || "").toLowerCase();
    if (!selected || !inst || inst !== selected) return;

    if (tapePaused.value) {
      pausedBuffer.unshift(tick);
      if (pausedBuffer.length > TAPE_CAP) pausedBuffer.length = TAPE_CAP;
      return;
    }

    const merged = [tick, ...tickTape.value];
    if (merged.length > TAPE_CAP) merged.length = TAPE_CAP;
    tickTape.value = merged;
  }

  function flushPausedBuffer() {
    if (!pausedBuffer.length) return;
    const merged = [...pausedBuffer, ...tickTape.value];
    pausedBuffer = [];
    if (merged.length > TAPE_CAP) merged.length = TAPE_CAP;
    tickTape.value = merged;
  }

  function handleEnvelope(body: WsEnvelope) {
    if (body.env) feedEnv.value = body.env;
    const type = body.type;
    const data = body.data || {};

    if (type === "hello") {
      connState.value = "open";
      retryCount.value = 0;
      stale.value = false;
      if (data.mode) {
        const m = String(data.mode).toLowerCase();
        mdSource.value = m === "ctp" || m === "mock" ? m : mdSource.value;
      }
      if (data.note) mdNote.value = String(data.note);
      if (data.corn_main) cornMain.value = String(data.corn_main);
      return;
    }

    if (type === "ping" || type === "pong") return;

    if (type === "tick") {
      const tick = data as Tick;
      if (tick.source) {
        const s = String(tick.source).toLowerCase();
        if (s === "ctp" || s === "mock") mdSource.value = s;
      }
      connState.value = "open";
      retryCount.value = 0;
      stale.value = false;
      lastTickAt.value = Date.now();
      setQuote(tick);
      pushTape(tick);
    }
  }

  function detachSocket() {
    if (!ws) return;
    const old = ws;
    ws = null;
    old.onopen = null;
    old.onmessage = null;
    old.onerror = null;
    old.onclose = null;
    try {
      old.close();
    } catch {
      /* ignore */
    }
  }

  function connect(reason: "open" | "reconnect" = "open") {
    const instQuery = buildInstQuery(opts.instruments.value);
    if (!instQuery) {
      closeSocket(true);
      connState.value = "idle";
      activeInstKey = "";
      return;
    }

    clearReconnect();
    intentionalClose = false;
    detachSocket();

    const generation = ++connectGeneration;
    activeInstKey = instQuery;
    connState.value = reason === "reconnect" ? "reconnecting" : "connecting";
    if (reason === "reconnect") stale.value = true;

    const proto = location.protocol === "https:" ? "wss" : "ws";
    const url = `${proto}://${location.host}/ws/md?inst=${encodeURIComponent(instQuery)}`;
    ws = new WebSocket(url);

    ws.onopen = () => {
      /* wait for hello before clearing stale */
    };

    ws.onmessage = (ev) => {
      if (generation !== connectGeneration) return;
      try {
        const body = JSON.parse(String(ev.data)) as WsEnvelope;
        handleEnvelope(body);
      } catch {
        console.warn("[useMdSocket] non-JSON message ignored");
      }
    };

    ws.onerror = () => {
      /* onclose handles reconnect */
    };

    ws.onclose = () => {
      if (generation !== connectGeneration) return;
      ws = null;
      if (intentionalClose) return;
      stale.value = true;
      retryCount.value += 1;
      if (retryCount.value >= MAX_RETRIES_BEFORE_ERROR) {
        connState.value = "error";
      } else {
        connState.value = "reconnecting";
      }
      reconnectTimer = setTimeout(() => connect("reconnect"), RECONNECT_MS);
    };
  }

  function reconnectNow() {
    retryCount.value = 0;
    connect("reconnect");
  }

  function closeSocket(intentional = true) {
    intentionalClose = intentional;
    connectGeneration += 1;
    clearReconnect();
    detachSocket();
  }

  function setTapePaused(paused: boolean) {
    tapePaused.value = paused;
    if (!paused) flushPausedBuffer();
  }

  function clearTape() {
    tickTape.value = [];
    pausedBuffer = [];
  }

  function dismissNote() {
    noteDismissed.value = true;
  }

  function seedEnvFromHealth(env?: string, mode?: string, note?: string) {
    if (env) feedEnv.value = env;
    if (mode) {
      const m = mode.toLowerCase();
      if (m === "ctp" || m === "mock") mdSource.value = m;
    }
    if (note) mdNote.value = note;
  }

  watch(
    () => buildInstQuery(opts.instruments.value),
    (next, prev) => {
      if (next === prev) return;
      if (!next) {
        closeSocket(true);
        connState.value = "idle";
        activeInstKey = "";
        return;
      }
      connect(prev ? "reconnect" : "open");
    },
  );

  watch(
    () => normalizeInstCode(opts.selectedInst.value).toLowerCase(),
    () => {
      clearTape();
    },
  );

  onUnmounted(() => {
    closeSocket(true);
  });

  return {
    connState,
    retryCount,
    mdSource,
    envLabel,
    mdNote,
    cornMain,
    lastTickAt,
    quotes,
    tickTape,
    tapePaused,
    stale,
    noteDismissed,
    subscribedCount,
    connect,
    reconnectNow,
    closeSocket,
    setTapePaused,
    clearTape,
    dismissNote,
    seedEnvFromHealth,
    activeInstKey: () => activeInstKey,
  };
}
