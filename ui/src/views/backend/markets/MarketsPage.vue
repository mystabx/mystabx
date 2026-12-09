<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from "vue";
import { useRoute, useRouter } from "vue-router";
import { fetchHealth } from "../../../api/health";
import DepthPanel from "../../../components/markets/DepthPanel.vue";
import MarketStatusBar from "../../../components/markets/MarketStatusBar.vue";
import QuoteBoard from "../../../components/markets/QuoteBoard.vue";
import TickTape from "../../../components/markets/TickTape.vue";
import WatchlistPanel from "../../../components/markets/WatchlistPanel.vue";
import {
  isMainInstrument,
  mainInstrumentStubs,
  normalizeInstCode,
} from "../../../data/instruments.stub";
import {
  FALLBACK_CORN_MAIN,
  useWatchlist,
} from "../../../composables/useWatchlist";
import { useMarketFeed } from "../../../composables/market/useMarketFeed";

const HISTORY_CAP = 48;

/** Left-list tab: 自选 watchlist vs 主连 catalog (former「数据」). */
const listMode = ref<"watch" | "all">("watch");

const route = useRoute();
const router = useRouter();

const {
  watchlist,
  hydrated,
  initFromDefault,
  add,
  remove,
  move,
  restoreDefault,
  has,
} = useWatchlist();

const selectedInst = ref("");
const cornMain = ref(FALLBACK_CORN_MAIN);
const bootLoading = ref(true);
const toast = ref("");
let toastTimer: ReturnType<typeof setTimeout> | null = null;

/** Rolling last prices per inst (lowercase key). */
const priceHistory = reactive<Record<string, number[]>>({});
/** First last seen this session — baseline for 涨跌. */
const sessionBase = reactive<Record<string, number>>({});
const sessionHigh = reactive<Record<string, number>>({});
const sessionLow = reactive<Record<string, number>>({});

/**
 * WS subscribe = watchlist + selected (+ corn_main).
 * 主连 tab browses all mains without opening WS for every stub —
 * list shows prices when the inst is already subscribed.
 */
const subscribeInstruments = computed(() => {
  if (!hydrated.value) return [] as string[];
  const list = watchlist.value.slice();
  const pushUnique = (raw: string) => {
    const code = normalizeInstCode(raw);
    if (!code) return;
    if (list.some((c) => c.toLowerCase() === code.toLowerCase())) return;
    list.push(code);
  };
  pushUnique(selectedInst.value);
  pushUnique(cornMain.value || FALLBACK_CORN_MAIN);
  return list;
});

const {
  connState,
  mdSource,
  envLabel,
  mdNote,
  cornMain: socketCornMain,
  lastTickAt,
  quotes,
  tickTape,
  tapePaused,
  stale,
  noteDismissed,
  subscribedCount,
  reconnectNow,
  setTapePaused,
  clearTape,
  dismissNote,
  seedEnvFromHealth,
} = useMarketFeed({
  instruments: subscribeInstruments,
  selectedInst,
});

const selectedQuote = computed(() => {
  const key = normalizeInstCode(selectedInst.value).toLowerCase();
  if (!key) return null;
  return quotes.value[key] || null;
});

const displayCornMain = computed(
  () => socketCornMain.value || cornMain.value || FALLBACK_CORN_MAIN,
);

const inWatchlist = computed(() =>
  selectedInst.value ? has(selectedInst.value) : false,
);

const selectedIsMain = computed(() =>
  selectedInst.value
    ? isMainInstrument(selectedInst.value, displayCornMain.value)
    : false,
);

const selectedKey = computed(() =>
  normalizeInstCode(selectedInst.value).toLowerCase(),
);

const selectedSeries = computed(
  () => priceHistory[selectedKey.value] || [],
);

const selectedBase = computed(
  () => sessionBase[selectedKey.value] ?? null,
);

const selectedHigh = computed(
  () => sessionHigh[selectedKey.value] ?? null,
);

const selectedLow = computed(
  () => sessionLow[selectedKey.value] ?? null,
);

function showToast(msg: string) {
  toast.value = msg;
  if (toastTimer) clearTimeout(toastTimer);
  toastTimer = setTimeout(() => {
    toast.value = "";
  }, 2200);
}

function syncUrl(inst: string) {
  const code = normalizeInstCode(inst);
  const cur = typeof route.query.inst === "string" ? route.query.inst : "";
  if ((code || "") === (cur || "")) return;
  router.replace({
    name: "backend-markets",
    query: code ? { inst: code } : {},
  });
}

function selectInst(code: string) {
  const next = normalizeInstCode(code);
  selectedInst.value = next;
  syncUrl(next);
}

function defaultInstForMode(): string {
  if (listMode.value === "all") {
    const mains = mainInstrumentStubs({
      cornMain: cornMain.value || FALLBACK_CORN_MAIN,
    });
    return (
      mains[0]?.code ||
      cornMain.value ||
      FALLBACK_CORN_MAIN
    );
  }
  return watchlist.value[0] || cornMain.value || FALLBACK_CORN_MAIN;
}

function ensureSelection() {
  const q =
    typeof route.query.inst === "string"
      ? normalizeInstCode(route.query.inst)
      : "";
  if (q) {
    selectedInst.value = q;
    return;
  }
  if (listMode.value === "all") {
    if (selectedInst.value) return;
    selectedInst.value = defaultInstForMode();
    syncUrl(selectedInst.value);
    return;
  }
  if (
    selectedInst.value &&
    watchlist.value.some(
      (c) => c.toLowerCase() === selectedInst.value.toLowerCase(),
    )
  ) {
    return;
  }
  selectedInst.value = defaultInstForMode();
  syncUrl(selectedInst.value);
}

function onAdd(code: string) {
  const result = add(code);
  if (!result.ok) {
    showToast(result.reason || "添加失败");
    return;
  }
  selectInst(normalizeInstCode(code));
  showToast(`已添加 ${normalizeInstCode(code)}`);
}

function onRemove(code: string) {
  const wasSelected =
    normalizeInstCode(code).toLowerCase() ===
    normalizeInstCode(selectedInst.value).toLowerCase();
  remove(code);
  if (wasSelected) {
    const next = watchlist.value[0] || "";
    selectedInst.value = next;
    syncUrl(next);
  }
}

function onRestoreDefault() {
  restoreDefault(cornMain.value || FALLBACK_CORN_MAIN);
  selectInst(watchlist.value[0] || cornMain.value);
}

function onAddSelectedToWatchlist() {
  if (!selectedInst.value) return;
  onAdd(selectedInst.value);
}

function onRemoveSelectedFromWatchlist() {
  if (!selectedInst.value) return;
  const code = normalizeInstCode(selectedInst.value);
  onRemove(code);
  showToast(`已移出 ${code}`);
}

function ingestQuote(instKey: string, last: number) {
  if (!instKey || !Number.isFinite(last)) return;
  if (sessionBase[instKey] == null) sessionBase[instKey] = last;
  const hi = sessionHigh[instKey];
  const lo = sessionLow[instKey];
  sessionHigh[instKey] = hi == null ? last : Math.max(hi, last);
  sessionLow[instKey] = lo == null ? last : Math.min(lo, last);

  const hist = priceHistory[instKey] ? [...priceHistory[instKey]] : [];
  const prev = hist[hist.length - 1];
  if (prev === last && hist.length > 0) return;
  hist.push(last);
  if (hist.length > HISTORY_CAP) hist.splice(0, hist.length - HISTORY_CAP);
  priceHistory[instKey] = hist;
}

watch(
  quotes,
  (map) => {
    for (const [key, tick] of Object.entries(map)) {
      if (tick?.last != null) ingestQuote(key, Number(tick.last));
    }
  },
  { deep: true },
);

watch(
  () => route.query.inst,
  (inst) => {
    if (typeof inst === "string" && normalizeInstCode(inst)) {
      selectedInst.value = normalizeInstCode(inst);
    }
  },
);

watch(listMode, () => {
  if (!hydrated.value) return;
  // Keep selection if still meaningful; otherwise pick a default for the tab.
  if (listMode.value === "all") {
    if (!selectedInst.value) selectInst(defaultInstForMode());
    return;
  }
  if (
    selectedInst.value &&
    watchlist.value.some(
      (c) => c.toLowerCase() === selectedInst.value.toLowerCase(),
    )
  ) {
    return;
  }
  if (watchlist.value.length) {
    selectInst(watchlist.value[0]);
  }
});

watch(watchlist, () => {
  if (!hydrated.value) return;
  if (listMode.value === "all") {
    if (!selectedInst.value) selectInst(defaultInstForMode());
    return;
  }
  if (!watchlist.value.length) {
    if (
      !(
        typeof route.query.inst === "string" &&
        normalizeInstCode(route.query.inst)
      )
    ) {
      selectedInst.value = "";
      syncUrl("");
    }
    return;
  }
  if (!selectedInst.value) {
    selectInst(watchlist.value[0]);
  }
});

onMounted(async () => {
  const health = await fetchHealth();
  const main =
    health?.md?.corn_main || health?.md?.default_inst || FALLBACK_CORN_MAIN;
  cornMain.value = main;
  socketCornMain.value = main;
  seedEnvFromHealth(
    health?.env || health?.md?.trading_env || health?.md?.env_mode,
    health?.md?.mode,
    health?.md?.note,
  );
  initFromDefault(main);
  ensureSelection();
  bootLoading.value = false;
});
</script>

<template>
  <div class="page markets-page">
    <main class="content markets">
      <MarketStatusBar
        :conn-state="connState"
        :md-source="mdSource"
        :env-label="envLabel"
        :subscribed-count="subscribedCount"
        :last-tick-at="lastTickAt"
        :md-note="mdNote"
        :note-dismissed="noteDismissed"
        :stale="stale"
        @reconnect="reconnectNow()"
        @dismiss-note="dismissNote()"
      />

      <div class="markets-grid">
        <WatchlistPanel
          v-model:mode="listMode"
          class="col-watch"
          :watchlist="watchlist"
          :selected-inst="selectedInst"
          :quotes="quotes"
          :price-history="priceHistory"
          :session-base="sessionBase"
          :corn-main="displayCornMain"
          :stale="stale"
          :loading="bootLoading"
          @select="selectInst"
          @add="onAdd"
          @remove="onRemove"
          @move="move"
          @restore-default="onRestoreDefault"
        />

        <QuoteBoard
          class="col-quote"
          :inst="selectedInst"
          :quote="selectedQuote"
          :ticks="tickTape"
          :price-series="selectedSeries"
          :session-base="selectedBase"
          :session-high="selectedHigh"
          :session-low="selectedLow"
          :corn-main="displayCornMain"
          :mark-as-main="selectedIsMain"
          :stale="stale"
          :loading="bootLoading"
          :in-watchlist="inWatchlist"
          :empty-watchlist="
            listMode === 'watch' &&
            hydrated &&
            !watchlist.length &&
            !selectedInst
          "
          @add-to-watchlist="onAddSelectedToWatchlist"
          @remove-from-watchlist="onRemoveSelectedFromWatchlist"
        />

        <div class="col-right">
          <DepthPanel
            :quote="selectedQuote"
            :session-base="selectedBase"
            :session-high="selectedHigh"
            :session-low="selectedLow"
            :stale="stale"
            :levels="5"
          />
          <TickTape
            :ticks="tickTape"
            :paused="tapePaused"
            :stale="stale"
            :buffer-size="500"
            @update:paused="setTapePaused"
            @clear="clearTape"
          />
        </div>
      </div>

      <p v-if="toast" class="markets-toast" role="status">{{ toast }}</p>
    </main>
  </div>
</template>

<style scoped>
.markets-page {
  flex: 1;
  min-height: 0;
  width: 100%;
  display: flex;
  flex-direction: column;
}

.markets {
  box-sizing: border-box;
  width: 100%;
  flex: 1;
  min-height: 0;
  /* 与后台 .content 规则一致：主列内 0 边距全宽铺满 */
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: 4px;
  max-width: none;
}

.markets-grid {
  display: grid;
  grid-template-columns: minmax(200px, 248px) minmax(0, 1fr) minmax(268px, 320px);
  gap: 0;
  align-items: stretch;
  flex: 1;
  min-height: 0;
  border: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  border-radius: var(--r-sm);
  overflow: hidden;
  background: var(--sunken);
}

.col-watch,
.col-quote,
.col-right {
  min-height: 0;
  height: 100%;
}

.col-watch {
  border-right: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
}

.col-quote {
  border-right: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
}

.col-right {
  display: flex;
  flex-direction: column;
  gap: 0;
  min-height: 0;
  background: color-mix(in srgb, var(--surface) 88%, var(--sunken));
}

.col-right > :deep(.depth) {
  flex-shrink: 0;
}

.col-right > :deep(.tape) {
  flex: 1 1 auto;
  min-height: 120px;
  border-top: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
}

.col-right > :deep(.depth),
.col-right > :deep(.tape) {
  border-radius: 0;
  border-left: none;
  border-right: none;
}

.col-right > :deep(.depth) {
  border-top: none;
}

.col-right > :deep(.tape) {
  border-bottom: none;
}

.markets-toast {
  position: fixed;
  left: 50%;
  bottom: 28px;
  transform: translateX(-50%);
  margin: 0;
  padding: 8px 14px;
  border-radius: 999px;
  background: color-mix(in srgb, var(--ink) 88%, transparent);
  color: var(--paper);
  font-size: 12.5px;
  font-weight: 600;
  z-index: 40;
  box-shadow: var(--shadow-2);
}

@media (max-width: 1099px) {
  .markets-grid {
    grid-template-columns: 1fr;
    min-height: 0;
    flex: none;
    gap: 0;
  }

  .col-watch {
    max-height: 300px;
    height: auto;
    border-right: none;
    border-bottom: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  }

  .col-quote {
    border-right: none;
    border-bottom: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
    height: auto;
    min-height: 360px;
  }

  .col-right {
    height: auto;
    display: grid;
    grid-template-columns: 1fr;
  }

  .col-right > :deep(.tape) {
    flex: none;
    max-height: 220px;
  }
}

@media (min-width: 700px) and (max-width: 1099px) {
  .col-right {
    grid-template-columns: 1fr 1fr;
  }
}
</style>
