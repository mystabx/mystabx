import { ref, watch, type Ref } from "vue";
import { normalizeInstCode } from "../data/instruments.stub";

export const RECENT_BROWSE_KEY = "mystabx.backend.watchlist.recent.v1";
const CAP = 40;

function readStored(): string[] {
  try {
    const raw = localStorage.getItem(RECENT_BROWSE_KEY);
    if (raw == null) return [];
    const parsed = JSON.parse(raw) as unknown;
    if (!Array.isArray(parsed)) return [];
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
    return [];
  }
}

function writeStored(list: string[]) {
  try {
    localStorage.setItem(RECENT_BROWSE_KEY, JSON.stringify(list));
  } catch {
    /* ignore */
  }
}

export type UseRecentBrowseResult = {
  recent: Ref<string[]>;
  touch: (code: string) => void;
  clear: () => void;
};

/** Recently viewed instruments (localStorage stub for 最近浏览). */
export function useRecentBrowse(): UseRecentBrowseResult {
  const recent = ref<string[]>(readStored());

  function touch(code: string) {
    const inst = normalizeInstCode(code);
    if (!inst) return;
    const key = inst.toLowerCase();
    const next = [
      inst,
      ...recent.value.filter((c) => c.toLowerCase() !== key),
    ].slice(0, CAP);
    recent.value = next;
  }

  function clear() {
    recent.value = [];
  }

  watch(
    recent,
    (list) => {
      writeStored(list);
    },
    { deep: true },
  );

  return { recent, touch, clear };
}
