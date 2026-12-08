<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import { useRoute, useRouter } from "vue-router";
import { fetchHealth } from "../../api/health";
import ChartPanel from "../../components/markets/ChartPanel.vue";
import MdConnectionBar from "../../components/markets/MdConnectionBar.vue";
import RightDock from "../../components/markets/RightDock.vue";
import WatchlistPanel from "../../components/markets/WatchlistPanel.vue";
import { normalizeInstCode } from "../../data/instruments.stub";
import {
  FALLBACK_CORN_MAIN,
  useWatchlist,
} from "../../composables/useWatchlist";
import { useMdSocket } from "../../composables/useMdSocket";
import { useTickSeries } from "../../composables/useTickSeries";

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

/** Subscribe set = watchlist + temporary deep-link inst if not in list. */
const subscribeInstruments = computed(() => {
  if (!hydrated.value) return [] as string[];
  const list = watchlist.value.slice();
  const sel = normalizeInstCode(selectedInst.value);
  if (sel && !list.some((c) => c.toLowerCase() === sel.toLowerCase())) {
    list.push(sel);
  }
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
} = useMdSocket({
  instruments: subscribeInstruments,
  selectedInst,
});

const { sparkOf, seriesOf, openOf } = useTickSeries(quotes, selectedInst);

const selectedQuote = computed(() => {
  const key = normalizeInstCode(selectedInst.value).toLowerCase();
  if (!key) return null;
  return quotes.value[key] || null;
});

const selectedSeries = computed(() => seriesOf(selectedInst.value));
const selectedOpen = computed(() => openOf(selectedInst.value));

const displayCornMain = computed(
  () => socketCornMain.value || cornMain.value || FALLBACK_CORN_MAIN,
);

const inWatchlist = computed(() =>
  selectedInst.value ? has(selectedInst.value) : false,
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

function ensureSelection() {
  const q =
    typeof route.query.inst === "string"
      ? normalizeInstCode(route.query.inst)
      : "";
  if (q) {
    selectedInst.value = q;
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
  selectedInst.value = watchlist.value[0] || cornMain.value || FALLBACK_CORN_MAIN;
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

watch(
  () => route.query.inst,
  (inst) => {
    if (typeof inst === "string" && normalizeInstCode(inst)) {
      selectedInst.value = normalizeInstCode(inst);
    }
  },
);

watch(watchlist, () => {
  if (!hydrated.value) return;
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
      <MdConnectionBar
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
          class="col-watch"
          :watchlist="watchlist"
          :selected-inst="selectedInst"
          :quotes="quotes"
          :corn-main="displayCornMain"
          :stale="stale"
          :loading="bootLoading"
          :spark-of="sparkOf"
          :open-of="openOf"
          @select="selectInst"
          @add="onAdd"
          @remove="onRemove"
          @move="move"
          @restore-default="onRestoreDefault"
        />

        <ChartPanel
          class="col-chart"
          :inst="selectedInst"
          :quote="selectedQuote"
          :corn-main="displayCornMain"
          :stale="stale"
          :loading="bootLoading"
          :in-watchlist="inWatchlist"
          :empty-watchlist="hydrated && !watchlist.length && !selectedInst"
          :series="selectedSeries"
          :session-open="selectedOpen"
          @add-to-watchlist="onAddSelectedToWatchlist"
        />

        <RightDock
          class="col-right"
          :inst="selectedInst"
          :quote="selectedQuote"
          :ticks="tickTape"
          :series="selectedSeries"
          :session-open="selectedOpen"
          :stale="stale"
          :paused="tapePaused"
          @update:paused="setTapePaused"
          @clear="clearTape"
        />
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
}

.markets {
  box-sizing: border-box;
  width: 100%;
  min-height: 100%;
  padding: 10px var(--gutter) 16px;
  display: grid;
  gap: 10px;
  max-width: none;
}

.markets-grid {
  display: grid;
  grid-template-columns: minmax(280px, 320px) minmax(0, 1fr) minmax(260px, 300px);
  gap: 10px;
  align-items: stretch;
  min-height: min(78vh, 820px);
}

.col-watch,
.col-chart,
.col-right {
  min-height: 0;
}

.col-right {
  min-height: 0;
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

@media (max-width: 1199px) {
  .markets-grid {
    grid-template-columns: minmax(240px, 280px) minmax(0, 1fr) minmax(240px, 280px);
  }
}

@media (max-width: 1099px) {
  .markets-grid {
    grid-template-columns: 1fr;
    min-height: 0;
  }

  .col-watch {
    max-height: 320px;
  }

  .col-chart {
    min-height: 360px;
  }
}
</style>
