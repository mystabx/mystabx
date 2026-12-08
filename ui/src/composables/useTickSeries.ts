import { shallowRef, watch, type Ref } from "vue";
import type { Tick } from "../api/types";
import { normalizeInstCode } from "../data/instruments.stub";

const SPARK_CAP = 32;
const SERIES_CAP = 400;

export type PricePoint = { t: number; p: number; vol: number };

/**
 * Per-instrument live price rings for sparklines / tick-aggregated charts.
 * Session open = first observed last price (no pre_settle in tick envelope).
 */
export function useTickSeries(
  quotes: Ref<Record<string, Tick>>,
  selectedInst: Ref<string>,
) {
  const history = shallowRef<Record<string, PricePoint[]>>({});
  const sessionOpen = shallowRef<Record<string, number>>({});

  watch(
    quotes,
    (q) => {
      const nextHist = { ...history.value };
      const nextOpen = { ...sessionOpen.value };
      let histChanged = false;
      let openChanged = false;

      for (const [key, tick] of Object.entries(q)) {
        const last = tick?.last;
        if (last == null || Number.isNaN(Number(last))) continue;
        const p = Number(last);
        const t = tick.ts ? Date.parse(tick.ts) : Date.now();
        const ts = Number.isFinite(t) ? t : Date.now();
        const vol = tick.vol != null ? Number(tick.vol) : 0;

        if (nextOpen[key] == null) {
          nextOpen[key] = p;
          openChanged = true;
        }

        const arr = (nextHist[key] || []).slice();
        const prev = arr[arr.length - 1];
        if (prev && prev.p === p && Math.abs(prev.t - ts) < 200) {
          continue;
        }
        arr.push({ t: ts, p, vol: Number.isFinite(vol) ? vol : 0 });
        if (arr.length > SERIES_CAP) arr.splice(0, arr.length - SERIES_CAP);
        nextHist[key] = arr;
        histChanged = true;
      }

      if (histChanged) history.value = nextHist;
      if (openChanged) sessionOpen.value = nextOpen;
    },
    { deep: true },
  );

  watch(selectedInst, () => {
    /* keep series across switches; consumers filter by key */
  });

  function keyOf(inst: string) {
    return normalizeInstCode(inst).toLowerCase();
  }

  function sparkOf(inst: string): number[] {
    const arr = history.value[keyOf(inst)] || [];
    return arr.slice(-SPARK_CAP).map((x) => x.p);
  }

  function seriesOf(inst: string): PricePoint[] {
    return history.value[keyOf(inst)] || [];
  }

  function openOf(inst: string): number | null {
    const v = sessionOpen.value[keyOf(inst)];
    return v == null ? null : v;
  }

  function resetInst(inst: string) {
    const k = keyOf(inst);
    if (!k) return;
    const nextH = { ...history.value };
    const nextO = { ...sessionOpen.value };
    delete nextH[k];
    delete nextO[k];
    history.value = nextH;
    sessionOpen.value = nextO;
  }

  return { history, sessionOpen, sparkOf, seriesOf, openOf, resetInst };
}
