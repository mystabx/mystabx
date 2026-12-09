/**
 * History bars for charts. Pages and chart containers share this instead of
 * calling `/api/md/history` ad hoc (frontend-components §4.4 / useBarFeed).
 */
import { onBeforeUnmount, ref, shallowRef, watch, type Ref } from "vue";
import { fetchMdHistory } from "../../api/market";
import type { HistoryBarDto } from "../../lib/chart/types";

export function useBarFeed(opts: {
  symbol: Ref<string>;
  period: Ref<string>;
  limit: Ref<number>;
  enabled?: Ref<boolean>;
}) {
  const bars = shallowRef<HistoryBarDto[]>([]);
  const loading = ref(false);
  const error = ref("");
  const source = ref("");
  let abort: AbortController | null = null;
  let seq = 0;

  async function reload() {
    if (opts.enabled && !opts.enabled.value) return;
    const symbol = opts.symbol.value.trim();
    if (!symbol) {
      bars.value = [];
      source.value = "";
      error.value = "";
      loading.value = false;
      return;
    }
    abort?.abort();
    const controller = new AbortController();
    abort = controller;
    const my = ++seq;
    loading.value = true;
    error.value = "";
    bars.value = [];
    try {
      const res = await fetchMdHistory({
        symbol,
        period: opts.period.value,
        limit: opts.limit.value,
        signal: controller.signal,
      });
      if (my !== seq) return;
      if (!res) {
        if (!controller.signal.aborted) error.value = "历史加载失败";
        return;
      }
      source.value = res.source || "";
      if (res.error && !res.bars?.length) {
        error.value = res.error;
        bars.value = [];
        return;
      }
      bars.value = res.bars || [];
    } finally {
      if (my === seq) loading.value = false;
    }
  }

  watch(
    [opts.symbol, opts.period, opts.limit, () => opts.enabled?.value ?? true],
    () => {
      void reload();
    },
    { immediate: true },
  );

  onBeforeUnmount(() => {
    seq += 1;
    abort?.abort();
  });

  return { bars, loading, error, source, reload };
}
