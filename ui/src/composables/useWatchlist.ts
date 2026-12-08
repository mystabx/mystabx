import { ref, watch, type Ref } from "vue";
import { normalizeInstCode } from "../data/instruments.stub";

export const WATCHLIST_STORAGE_KEY = "mystabx.backend.markets.watchlist.v1";
export const FALLBACK_CORN_MAIN = "c2705";

function readStored(): string[] | null {
  try {
    const raw = localStorage.getItem(WATCHLIST_STORAGE_KEY);
    if (raw == null) return null;
    const parsed = JSON.parse(raw) as unknown;
    if (!Array.isArray(parsed)) return null;
    const out: string[] = [];
    const seen = new Set<string>();
    for (const item of parsed) {
      const code = normalizeInstCode(String(item || ""));
      if (!code) continue;
      const key = code.toLowerCase();
      if (seen.has(key)) continue;
      seen.add(key);
      out.push(code);
    }
    return out;
  } catch {
    return null;
  }
}

function writeStored(list: string[]) {
  try {
    localStorage.setItem(WATCHLIST_STORAGE_KEY, JSON.stringify(list));
  } catch {
    /* ignore quota / private mode */
  }
}

export type UseWatchlistResult = {
  watchlist: Ref<string[]>;
  hydrated: Ref<boolean>;
  initFromDefault: (cornMain: string) => void;
  add: (code: string) => { ok: boolean; reason?: string };
  remove: (code: string) => void;
  move: (code: string, dir: "top" | "up" | "down") => void;
  restoreDefault: (cornMain: string) => void;
  has: (code: string) => boolean;
};

/** Persist markets watchlist in localStorage; order = display / subscribe order. */
export function useWatchlist(): UseWatchlistResult {
  const watchlist = ref<string[]>([]);
  const hydrated = ref(false);

  function initFromDefault(cornMain: string) {
    const stored = readStored();
    if (stored !== null) {
      watchlist.value = stored;
    } else {
      const main = normalizeInstCode(cornMain) || FALLBACK_CORN_MAIN;
      watchlist.value = [main];
      writeStored(watchlist.value);
    }
    hydrated.value = true;
  }

  function has(code: string): boolean {
    const key = normalizeInstCode(code).toLowerCase();
    return watchlist.value.some((c) => c.toLowerCase() === key);
  }

  function add(code: string): { ok: boolean; reason?: string } {
    const inst = normalizeInstCode(code);
    if (!inst) return { ok: false, reason: "请输入合约代码" };
    if (has(inst)) return { ok: false, reason: "已在自选中" };
    watchlist.value = [...watchlist.value, inst];
    return { ok: true };
  }

  function remove(code: string) {
    const key = normalizeInstCode(code).toLowerCase();
    watchlist.value = watchlist.value.filter((c) => c.toLowerCase() !== key);
  }

  function move(code: string, dir: "top" | "up" | "down") {
    const key = normalizeInstCode(code).toLowerCase();
    const idx = watchlist.value.findIndex((c) => c.toLowerCase() === key);
    if (idx < 0) return;
    const next = watchlist.value.slice();
    const [row] = next.splice(idx, 1);
    if (dir === "top") {
      next.unshift(row);
    } else if (dir === "up" && idx > 0) {
      next.splice(idx - 1, 0, row);
    } else if (dir === "down" && idx <= next.length) {
      next.splice(Math.min(idx + 1, next.length), 0, row);
    } else {
      next.splice(idx, 0, row);
      return;
    }
    watchlist.value = next;
  }

  function restoreDefault(cornMain: string) {
    const main = normalizeInstCode(cornMain) || FALLBACK_CORN_MAIN;
    watchlist.value = [main];
  }

  watch(
    watchlist,
    (list) => {
      if (!hydrated.value) return;
      writeStored(list);
    },
    { deep: true },
  );

  return {
    watchlist,
    hydrated,
    initFromDefault,
    add,
    remove,
    move,
    restoreDefault,
    has,
  };
}
