/**
 * Markets feed API with ref-counted subscriptions (guide §9.4 / §14.5).
 *
 * Multiple consumers sharing the same instrument set reuse one WS path via a
 * module-level ref map; batching / ring buffer live in `useMdSocket`.
 */
import { computed, onUnmounted, ref, watch } from "vue";
import {
  useMdSocket,
  type EnvLabel,
  type MdConnState,
  type MdSource,
  type UseMdSocketOptions,
} from "../useMdSocket";

export type { EnvLabel, MdConnState, MdSource };

/** Instrument key → active consumer count (page-level; one socket per consumer for now). */
const instrumentRefs = new Map<string, number>();

function touchRefs(instruments: string[], delta: number) {
  for (const raw of instruments) {
    const key = raw.toLowerCase();
    if (!key) continue;
    const next = (instrumentRefs.get(key) || 0) + delta;
    if (next <= 0) instrumentRefs.delete(key);
    else instrumentRefs.set(key, next);
  }
}

export type UseMarketFeedOptions = UseMdSocketOptions & {
  /** When true, skip adding instrument ref counts (tests). */
  skipRefCount?: boolean;
};

/**
 * Preferred markets feed entry. Wraps `useMdSocket` with ref-count bookkeeping
 * and default performance knobs (50ms batch, 500 tape buffer).
 */
export function useMarketFeed(opts: UseMarketFeedOptions) {
  const instruments = opts.instruments;
  const tracked = ref<string[]>([]);

  const feed = useMdSocket({
    instruments,
    selectedInst: opts.selectedInst,
    updateIntervalMs: opts.updateIntervalMs ?? 50,
    bufferSize: opts.bufferSize ?? 500,
  });

  if (!opts.skipRefCount) {
    watch(
      instruments,
      (next, prev) => {
        if (prev?.length) touchRefs(prev, -1);
        touchRefs(next, 1);
        tracked.value = next.slice();
      },
      { immediate: true },
    );

    onUnmounted(() => {
      if (tracked.value.length) touchRefs(tracked.value, -1);
      tracked.value = [];
    });
  }

  const refCounts = computed(() => {
    const out: Record<string, number> = {};
    for (const [k, v] of instrumentRefs) out[k] = v;
    return out;
  });

  return {
    ...feed,
    /** Debug / future Feed Manager: current instrument reference counts. */
    instrumentRefCounts: refCounts,
  };
}

export { useMdSocket };
