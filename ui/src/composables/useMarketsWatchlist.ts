import { computed, ref, watch } from "vue";

const STORAGE_KEY = "mystabx.backend.markets.watchlist.v1";

function readIds(): string[] {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return [];
    const parsed = JSON.parse(raw) as unknown;
    if (!Array.isArray(parsed)) return [];
    return parsed.filter((x): x is string => typeof x === "string");
  } catch {
    return [];
  }
}

/** Persisted watchlist ids for `#/backend/markets` (§12.6). */
export function useMarketsWatchlist() {
  const ids = ref<string[]>(readIds());

  watch(
    ids,
    (next) => {
      try {
        localStorage.setItem(STORAGE_KEY, JSON.stringify(next));
      } catch {
        /* ignore quota */
      }
    },
    { deep: true },
  );

  const idSet = computed(() => new Set(ids.value));

  function has(id: string) {
    return idSet.value.has(id);
  }

  function toggle(id: string) {
    if (idSet.value.has(id)) {
      ids.value = ids.value.filter((x) => x !== id);
    } else {
      ids.value = [...ids.value, id];
    }
  }

  function clear() {
    ids.value = [];
  }

  return { ids, has, toggle, clear };
}
