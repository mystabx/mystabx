/**
 * Portal ↔ 后台 tab reuse: focus an existing same-origin tab when possible.
 * Strategy: BroadcastChannel ping → peer window.focus(); else named window.open.
 */

export type ShellTabRole = "portal" | "backend";

const CHANNEL = "mystabx-shell-tabs";
const WINDOW_NAME: Record<ShellTabRole, string> = {
  portal: "mystabx-portal",
  backend: "mystabx-backend",
};

type FocusMsg = { type: "focus"; role: ShellTabRole; reqId: string };
type AckMsg = { type: "ack"; role: ShellTabRole; reqId: string };
type ShellMsg = FocusMsg | AckMsg;

const ACK_WAIT_MS = 180;

let channel: BroadcastChannel | null = null;
let localRole: ShellTabRole = "portal";
let listening = false;

function appBaseUrl(): string {
  return `${window.location.origin}${window.location.pathname}`;
}

function urlFor(role: ShellTabRole): string {
  return role === "backend" ? `${appBaseUrl()}#/backend/home` : `${appBaseUrl()}#/home`;
}

function getChannel(): BroadcastChannel | null {
  if (typeof window === "undefined" || typeof BroadcastChannel === "undefined") return null;
  if (!channel) channel = new BroadcastChannel(CHANNEL);
  return channel;
}

function openNamed(role: ShellTabRole): boolean {
  // Do not use noopener — named targets must stay addressable for reuse.
  // Must run inside the click turn; awaiting first lets the browser block the popup.
  const w = window.open(urlFor(role), WINDOW_NAME[role]);
  if (!w || w.closed) return false;
  try {
    w.focus();
  } catch {
    /* ignore */
  }
  return true;
}

/** Last resort when popup is blocked: navigate this tab. */
function navigateHere(role: ShellTabRole) {
  window.location.hash = role === "backend" ? "/backend/home" : "/home";
}

function requestFocus(role: ShellTabRole): Promise<boolean> {
  const ch = getChannel();
  if (!ch) return Promise.resolve(false);

  const reqId = `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
  return new Promise((resolve) => {
    let settled = false;
    const onMsg = (ev: MessageEvent<ShellMsg>) => {
      const data = ev.data;
      if (!data || data.type !== "ack" || data.role !== role || data.reqId !== reqId) return;
      if (settled) return;
      settled = true;
      ch.removeEventListener("message", onMsg);
      resolve(true);
    };
    ch.addEventListener("message", onMsg);
    ch.postMessage({ type: "focus", role, reqId } satisfies FocusMsg);
    window.setTimeout(() => {
      if (settled) return;
      settled = true;
      ch.removeEventListener("message", onMsg);
      resolve(false);
    }, ACK_WAIT_MS);
  });
}

/** Call once from AppShell; updates role as portal/backend route changes. */
export function bindShellTabRole(role: ShellTabRole) {
  localRole = role;
  if (typeof window === "undefined") return;
  try {
    // Hint for future named open from the other shell (best-effort).
    if (!window.name || window.name === WINDOW_NAME.portal || window.name === WINDOW_NAME.backend) {
      window.name = WINDOW_NAME[role];
    }
  } catch {
    /* ignore */
  }

  if (listening) return;
  listening = true;
  const ch = getChannel();
  if (!ch) return;

  ch.addEventListener("message", (ev: MessageEvent<ShellMsg>) => {
    const data = ev.data;
    if (!data || data.type !== "focus") return;
    if (data.role !== localRole) return;
    try {
      window.focus();
    } catch {
      /* ignore */
    }
    ch.postMessage({ type: "ack", role: localRole, reqId: data.reqId } satisfies AckMsg);
  });
}

/** Open or focus 量化平台演示（后台）. Portal tab stays when popup allowed. */
export function openOrFocusBackendTab() {
  if (typeof window === "undefined") return;
  if (localRole === "backend") {
    try {
      window.focus();
    } catch {
      /* ignore */
    }
    return;
  }
  // Named window.open first (sync, gesture-safe) — reuses mystabx-backend if open.
  // BroadcastChannel is best-effort for peers that lost window.name.
  void requestFocus("backend");
  if (!openNamed("backend")) navigateHere("backend");
}

/** Open or focus 知识平台（门户）. Backend tab stays when popup allowed. */
export function openOrFocusPortalTab() {
  if (typeof window === "undefined") return;
  if (localRole === "portal") {
    try {
      window.focus();
    } catch {
      /* ignore */
    }
    return;
  }
  void requestFocus("portal");
  if (!openNamed("portal")) navigateHere("portal");
}

/** @deprecated use openOrFocusBackendTab */
export function openBackendHomeTab() {
  void openOrFocusBackendTab();
}
