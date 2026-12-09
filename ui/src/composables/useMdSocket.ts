import {
  computed,
  onUnmounted,
  ref,
  shallowRef,
  watch,
  type Ref,
} from "vue";
import type { Tick, WsEnvelope } from "../api/types";
import { normalizeInstCode } from "../data/instruments.stub";
import {
  hubActiveInstKey,
  hubReconnect,
  hubSubscribe,
} from "./market/mdFeedHub";

export type MdConnState =
  | "idle"
  | "connecting"
  | "open"
  | "reconnecting"
  | "error";

export type MdSource = "mock" | "ctp" | "";

export type EnvLabel = "sim" | "live" | "—";

/** Default tape ring buffer (guide §6.6 / §14). */
const DEFAULT_TAPE_CAP = 500;
const DEFAULT_UPDATE_MS = 50;
const SEQ_GAP_THRESHOLD = 50;

export function normalizeTradingEnv(
  raw: string | undefined | null,
): "sim" | "live" | "" {
  const e = (raw || "").toLowerCase().trim();
  if (e === "sim" || e === "simulation" || e === "paper") return "sim";
  if (e === "live" || e === "prod" || e === "production" || e === "real")
    return "live";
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
  /** Batch commit window in ms (guide §6.6). */
  updateIntervalMs?: number;
  /** Tick tape ring-buffer cap. */
  bufferSize?: number;
};

export function useMdSocket(opts: UseMdSocketOptions) {
  const updateIntervalMs = opts.updateIntervalMs ?? DEFAULT_UPDATE_MS;
  const tapeCap = opts.bufferSize ?? DEFAULT_TAPE_CAP;

  const connState = ref<MdConnState>("idle");
  const retryCount = ref(0);
  const mdSource = ref<MdSource>("");
  const feedEnv = ref("");
  const mdNote = ref("");
  const cornMain = ref("");
  const lastTickAt = ref<number | null>(null);
  const quotes = shallowRef<Record<string, Tick>>({});
  const tickTape = shallowRef<Tick[]>([]);
  const tapePaused = ref(false);
  const stale = ref(false);
  const noteDismissed = ref(false);

  let pausedBuffer: Tick[] = [];
  let hub: ReturnType<typeof hubSubscribe> | null = null;

  /** Non-reactive pending quotes (latest-wins per inst). */
  const pendingQuotes = new Map<string, Tick>();
  /** Non-reactive pending tape ticks (newest first). */
  let pendingTape: Tick[] = [];
  let flushTimer: ReturnType<typeof setTimeout> | null = null;
  let lastSeq: number | null = null;
  let pageHidden = typeof document !== "undefined" && document.hidden;
  let hiddenFlushNeeded = false;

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

  function clearFlushTimer() {
    if (flushTimer) {
      clearTimeout(flushTimer);
      flushTimer = null;
    }
  }

  function scheduleFlush() {
    if (pageHidden) {
      hiddenFlushNeeded = true;
      return;
    }
    if (flushTimer != null) return;
    flushTimer = setTimeout(() => {
      flushTimer = null;
      flushPending();
    }, updateIntervalMs);
  }

  function flushPending() {
    if (typeof performance !== "undefined" && performance.mark) {
      performance.mark("md-batch-start");
    }

    if (pendingQuotes.size) {
      const next = { ...quotes.value };
      for (const [k, tick] of pendingQuotes) {
        next[k] = tick;
      }
      pendingQuotes.clear();
      quotes.value = next;
    }

    if (pendingTape.length) {
      if (!tapePaused.value) {
        const merged = [...pendingTape, ...tickTape.value];
        if (merged.length > tapeCap) merged.length = tapeCap;
        tickTape.value = merged;
      } else {
        for (const t of pendingTape) {
          pausedBuffer.unshift(t);
        }
        if (pausedBuffer.length > tapeCap) pausedBuffer.length = tapeCap;
      }
      pendingTape = [];
    }

    if (typeof performance !== "undefined" && performance.mark) {
      performance.mark("md-batch-end");
      try {
        performance.measure("md-batch", "md-batch-start", "md-batch-end");
      } catch {
        /* ignore duplicate measure names */
      }
    }
  }

  function queueQuote(tick: Tick) {
    const inst = normalizeInstCode(tick.inst || "");
    if (!inst) return;
    pendingQuotes.set(inst.toLowerCase(), { ...tick, inst });
    scheduleFlush();
  }

  function queueTape(tick: Tick) {
    const selected = normalizeInstCode(opts.selectedInst.value).toLowerCase();
    const inst = normalizeInstCode(tick.inst || "").toLowerCase();
    if (!selected || !inst || inst !== selected) return;
    pendingTape.unshift(tick);
    if (pendingTape.length > tapeCap) pendingTape.length = tapeCap;
    scheduleFlush();
  }

  function flushPausedBuffer() {
    if (!pausedBuffer.length) return;
    const merged = [...pausedBuffer, ...tickTape.value];
    pausedBuffer = [];
    if (merged.length > tapeCap) merged.length = tapeCap;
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
      lastSeq = null;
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
      const seq = body.seq ?? tick.seq;
      if (typeof seq === "number") {
        if (lastSeq != null && seq > lastSeq + 1) {
          const gap = seq - lastSeq;
          if (gap > SEQ_GAP_THRESHOLD) {
            stale.value = true;
            /* gap too large — keep listening; caller may refresh snapshot later */
          }
        }
        lastSeq = seq;
      }
      if (tick.source) {
        const s = String(tick.source).toLowerCase();
        if (s === "ctp" || s === "mock") mdSource.value = s;
      }
      connState.value = "open";
      retryCount.value = 0;
      if (!pageHidden) stale.value = false;
      lastTickAt.value = Date.now();
      queueQuote(tick);
      queueTape(tick);
    }
  }

  function reconnectNow() {
    retryCount.value = 0;
    hubReconnect();
  }

  function closeSocket() {
    clearFlushTimer();
    pendingQuotes.clear();
    pendingTape = [];
    hub?.close();
    hub = null;
  }

  function setTapePaused(paused: boolean) {
    tapePaused.value = paused;
    if (!paused) flushPausedBuffer();
  }

  function clearTape() {
    tickTape.value = [];
    pausedBuffer = [];
    pendingTape = [];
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

  function onVisibility() {
    pageHidden = document.hidden;
    if (pageHidden) {
      clearFlushTimer();
      return;
    }
    if (hiddenFlushNeeded || pendingQuotes.size || pendingTape.length) {
      hiddenFlushNeeded = false;
      flushPending();
    }
    stale.value = false;
  }

  if (typeof document !== "undefined") {
    document.addEventListener("visibilitychange", onVisibility);
  }

  hub = hubSubscribe(opts.instruments.value, {
    onStatus(state, n) {
      connState.value = state;
      retryCount.value = n;
      if (state === "reconnecting" || state === "error") stale.value = true;
    },
    onMessage(body) {
      handleEnvelope(body);
    },
  });

  watch(
    () => buildInstQuery(opts.instruments.value),
    (next) => {
      hub?.update(next ? next.split(",") : []);
    },
  );

  watch(
    () => normalizeInstCode(opts.selectedInst.value).toLowerCase(),
    () => {
      clearTape();
    },
  );

  onUnmounted(() => {
    if (typeof document !== "undefined") {
      document.removeEventListener("visibilitychange", onVisibility);
    }
    closeSocket();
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
    reconnectNow,
    closeSocket,
    setTapePaused,
    clearTape,
    dismissNote,
    seedEnvFromHealth,
    activeInstKey: () => hubActiveInstKey(),
  };
}
