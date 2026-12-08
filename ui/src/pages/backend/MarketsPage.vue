<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import { useRoute, useRouter } from "vue-router";
import { fetchHealth } from "../../api/health";
import DepthPanel from "../../components/markets/DepthPanel.vue";
import MdConnectionBar from "../../components/markets/MdConnectionBar.vue";
import QuoteBoard from "../../components/markets/QuoteBoard.vue";
import TickTape from "../../components/markets/TickTape.vue";
import WatchlistPanel from "../../components/markets/WatchlistPanel.vue";
import { normalizeInstCode } from "../../data/instruments.stub";
import {
  FALLBACK_CORN_MAIN,
  useWatchlist,
} from "../../composables/useWatchlist";
import { useMdSocket } from "../../composables/useMdSocket";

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
  // WS connect is driven by subscribeInstruments watch inside useMdSocket.
});
</script>

<template>
  <div class="page markets-page">
    <main class="content markets">
      <header class="markets-intro">
        <p class="hero-kicker">量化平台演示 · 行情</p>
        <h1>行情</h1>
        <p class="lede">
          国内期货合约报价观看与自选管理。数据经
          <code>/ws/md</code>
          推送；本页不下单。
        </p>
      </header>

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
          :corn-main="displayCornMain"
          :stale="stale"
          :loading="bootLoading"
          :in-watchlist="inWatchlist"
          :empty-watchlist="hydrated && !watchlist.length && !selectedInst"
          @add-to-watchlist="onAddSelectedToWatchlist"
        />

        <div class="col-right">
          <DepthPanel :quote="selectedQuote" :stale="stale" />
          <TickTape
            :ticks="tickTape"
            :paused="tapePaused"
            :stale="stale"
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
}

.markets {
  box-sizing: border-box;
  width: 100%;
  min-height: 100%;
  padding: 16px var(--gutter) 28px;
  display: grid;
  gap: 12px;
  max-width: none;
}

.markets-intro h1 {
  font-family: var(--font-display);
  font-size: clamp(1.45rem, 2.2vw, 1.85rem);
  letter-spacing: -0.02em;
  margin: 4px 0 6px;
}

.lede {
  color: var(--ink-2);
  line-height: 1.5;
  font-size: 13.5px;
  margin: 0 0 4px;
}

.lede code {
  font-family: var(--font-code);
  font-size: 12px;
  background: var(--code-bg);
  padding: 1px 5px;
  border-radius: 4px;
}

.markets-grid {
  display: grid;
  grid-template-columns: minmax(220px, 250px) minmax(0, 1fr) minmax(280px, 320px);
  gap: 12px;
  align-items: stretch;
  min-height: min(70vh, 720px);
}

.col-watch,
.col-quote,
.col-right {
  min-height: 0;
}

.col-right {
  display: flex;
  flex-direction: column;
  gap: 12px;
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

@media (max-width: 1099px) {
  .markets-grid {
    grid-template-columns: 1fr;
    min-height: 0;
  }

  .col-watch {
    max-height: 280px;
  }

  .col-right {
    display: grid;
    grid-template-columns: 1fr;
  }
}

@media (min-width: 700px) and (max-width: 1099px) {
  .col-right {
    grid-template-columns: 1fr 1fr;
  }
}
</style>
