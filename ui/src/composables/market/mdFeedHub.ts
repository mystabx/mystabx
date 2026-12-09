/**
 * One `/ws/md` for the whole page. Listeners ref-count instruments;
 * the socket reconnects only when the union of subscriptions changes.
 */
import type { WsEnvelope } from "../../api/types";
import { normalizeInstCode } from "../../data/instruments.stub";

export type HubStatus =
  | "idle"
  | "connecting"
  | "open"
  | "reconnecting"
  | "error";

type Listener = {
  onStatus: (state: HubStatus, retry: number) => void;
  onMessage: (body: WsEnvelope) => void;
};

const RECONNECT_MS = 1500;
const MAX_RETRIES = 5;

const listeners = new Map<number, { instruments: string[]; listener: Listener }>();
let nextId = 1;
let ws: WebSocket | null = null;
let generation = 0;
let retry = 0;
let timer: ReturnType<typeof setTimeout> | null = null;
let activeKey = "";
let openedOnce = false;
let lastStatus: HubStatus = "idle";

function buildQuery(): string {
  const seen = new Set<string>();
  const parts: string[] = [];
  for (const row of listeners.values()) {
    for (const raw of row.instruments) {
      const code = normalizeInstCode(raw);
      if (!code) continue;
      const key = code.toLowerCase();
      if (seen.has(key)) continue;
      seen.add(key);
      parts.push(code);
    }
  }
  return parts.join(",");
}

function emitStatus(state: HubStatus) {
  lastStatus = state;
  for (const row of listeners.values()) {
    row.listener.onStatus(state, retry);
  }
}

function clearTimer() {
  if (timer) {
    clearTimeout(timer);
    timer = null;
  }
}

function detach() {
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

function connect(reason: "open" | "reconnect") {
  const query = buildQuery();
  if (!query) {
    clearTimer();
    generation += 1;
    detach();
    activeKey = "";
    emitStatus("idle");
    return;
  }
  if (
    query === activeKey &&
    ws &&
    (ws.readyState === WebSocket.OPEN || ws.readyState === WebSocket.CONNECTING)
  ) {
    return;
  }
  clearTimer();
  detach();
  const gen = ++generation;
  activeKey = query;
  emitStatus(reason === "reconnect" || openedOnce ? "reconnecting" : "connecting");
  const proto = location.protocol === "https:" ? "wss" : "ws";
  const socket = new WebSocket(
    `${proto}://${location.host}/ws/md?inst=${encodeURIComponent(query)}`,
  );
  ws = socket;
  socket.onmessage = (ev) => {
    if (gen !== generation) return;
    let body: WsEnvelope;
    try {
      body = JSON.parse(String(ev.data)) as WsEnvelope;
    } catch {
      return;
    }
    if ((body.type === "hello" || body.type === "tick") && lastStatus !== "open") {
      retry = 0;
      openedOnce = true;
      emitStatus("open");
    } else if (body.type === "hello" || body.type === "tick") {
      retry = 0;
      openedOnce = true;
    }
    for (const row of listeners.values()) {
      row.listener.onMessage(body);
    }
  };
  socket.onerror = () => {
    /* onclose reconnects */
  };
  socket.onclose = () => {
    if (gen !== generation) return;
    ws = null;
    if (!buildQuery()) {
      emitStatus("idle");
      return;
    }
    retry += 1;
    emitStatus(retry >= MAX_RETRIES ? "error" : "reconnecting");
    timer = setTimeout(() => connect("reconnect"), RECONNECT_MS);
  };
}

export function hubSubscribe(instruments: string[], listener: Listener) {
  const id = nextId++;
  listeners.set(id, { instruments: instruments.slice(), listener });
  const query = buildQuery();
  if (
    query &&
    query === activeKey &&
    ws &&
    (ws.readyState === WebSocket.OPEN || ws.readyState === WebSocket.CONNECTING)
  ) {
    listener.onStatus(lastStatus === "idle" ? "connecting" : lastStatus, retry);
  } else {
    connect(openedOnce ? "reconnect" : "open");
  }
  return {
    update(next: string[]) {
      const row = listeners.get(id);
      if (!row) return;
      row.instruments = next.slice();
      connect(openedOnce ? "reconnect" : "open");
    },
    close() {
      listeners.delete(id);
      connect(listeners.size ? "reconnect" : "open");
    },
  };
}

export function hubReconnect() {
  retry = 0;
  activeKey = "";
  connect("reconnect");
}

export function hubActiveInstKey() {
  return activeKey;
}
