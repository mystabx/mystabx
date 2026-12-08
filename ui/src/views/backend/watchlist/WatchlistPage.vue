<script setup lang="ts">
/**
 * 「自选」— 宽表自选 + 右侧双图（同周期芯片、默认不同）/ MACD 副图三栏（无下单）。
 */
import { computed, onMounted, reactive, ref, watch } from "vue";
import { useRoute, useRouter } from "vue-router";
import { fetchHealth } from "../../../api/health";
import type { Tick } from "../../../api/types";
import IntradayAreaChart from "../../../components/markets/IntradayAreaChart.vue";
import MacdPane from "../../../components/markets/MacdPane.vue";
import MdConnectionBar from "../../../components/markets/MdConnectionBar.vue";
import PriceChart from "../../../components/markets/PriceChart.vue";
import {
  INDICATORS,
  TIMEFRAMES,
  isIndicatorId,
  isTimeframeId,
  type IndicatorId,
  type TimeframeId,
} from "../../../components/markets/chartBars";
import {
  formatPct,
  formatPrice,
  formatSigned,
  formatVol,
  sessionChange,
} from "../../../components/markets/format";
import {
  FALLBACK_CORN_MAIN,
  useWatchlist,
} from "../../../composables/useWatchlist";
import { useMdSocket } from "../../../composables/useMdSocket";
import { useRecentBrowse } from "../../../composables/useRecentBrowse";
import {
  instrumentName,
  isMainInstrument,
  normalizeInstCode,
} from "../../../data/instruments.stub";

const HISTORY_CAP = 64;
const ROUTE_NAME = "backend-watchlist";
const K_DEFAULT_TF_KEY = "mystabx.backend.watchlist.kDefaultTf";
const INDICATOR_DEFAULT_KEY = "mystabx.backend.watchlist.indicatorDefault";

function readKDefaultTf(): TimeframeId {
  try {
    const raw = localStorage.getItem(K_DEFAULT_TF_KEY) || "";
    if (isTimeframeId(raw) && raw !== "tick") return raw;
  } catch {
    /* ignore */
  }
  return "1d";
}

function readIndicatorDefault(): IndicatorId {
  try {
    const raw = localStorage.getItem(INDICATOR_DEFAULT_KEY) || "";
    if (isIndicatorId(raw)) return raw;
  } catch {
    /* ignore */
  }
  return "macd";
}

type TabId = "watch" | "recent";

const route = useRoute();
const router = useRouter();

const {
  watchlist,
  hydrated,
  initFromDefault,
  add,
  remove,
  restoreDefault,
  has,
} = useWatchlist();
const { recent, touch } = useRecentBrowse();

const tab = ref<TabId>("watch");
const query = ref("");
const selectedInst = ref("");
const cornMain = ref(FALLBACK_CORN_MAIN);
const bootLoading = ref(true);
const toast = ref("");
let toastTimer: ReturnType<typeof setTimeout> | null = null;

const priceHistory = reactive<Record<string, number[]>>({});
const sessionBase = reactive<Record<string, number>>({});
const sessionHigh = reactive<Record<string, number>>({});
const sessionLow = reactive<Record<string, number>>({});

/** 上图默认分时；下图默认日K（或本地记忆的非分时周期）。 */
const intraTf = ref<TimeframeId>("tick");
const kTf = ref<TimeframeId>(readKDefaultTf());
const indicator = ref<IndicatorId>(readIndicatorDefault());

function setIntraTf(id: TimeframeId) {
  intraTf.value = id;
}

function setKTf(id: TimeframeId) {
  kTf.value = id;
  if (id === "tick") return;
  try {
    localStorage.setItem(K_DEFAULT_TF_KEY, id);
  } catch {
    /* ignore */
  }
}

function setIndicator(id: IndicatorId) {
  indicator.value = id;
  try {
    localStorage.setItem(INDICATOR_DEFAULT_KEY, id);
  } catch {
    /* ignore */
  }
}

const subscribeInstruments = computed(() => {
  if (!hydrated.value) return [] as string[];
  const list = watchlist.value.slice();
  const pushUnique = (raw: string) => {
    const code = normalizeInstCode(raw);
    if (!code) return;
    if (list.some((c) => c.toLowerCase() === code.toLowerCase())) return;
    list.push(code);
  };
  for (const c of recent.value) pushUnique(c);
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
  stale,
  noteDismissed,
  subscribedCount,
  reconnectNow,
  dismissNote,
  seedEnvFromHealth,
} = useMdSocket({
  instruments: subscribeInstruments,
  selectedInst,
});

const displayCornMain = computed(
  () => socketCornMain.value || cornMain.value || FALLBACK_CORN_MAIN,
);

const selectedQuote = computed(() => {
  const key = normalizeInstCode(selectedInst.value).toLowerCase();
  if (!key) return null;
  return quotes.value[key] || null;
});

const selectedKey = computed(() =>
  normalizeInstCode(selectedInst.value).toLowerCase(),
);

const selectedSeries = computed(
  () => priceHistory[selectedKey.value] || [],
);

const selectedBase = computed(
  () => sessionBase[selectedKey.value] ?? null,
);

const selectedChg = computed(() =>
  sessionChange(selectedQuote.value?.last, selectedBase.value),
);

const selectedName = computed(() =>
  selectedInst.value ? instrumentName(selectedInst.value) : "—",
);

const selectedIsMain = computed(() =>
  selectedInst.value
    ? isMainInstrument(selectedInst.value, displayCornMain.value)
    : false,
);

const sourceCodes = computed(() =>
  tab.value === "watch" ? watchlist.value : recent.value,
);

const filteredCodes = computed(() => {
  const q = query.value.trim().toLowerCase();
  if (!q) return sourceCodes.value;
  return sourceCodes.value.filter((code) => {
    const name = instrumentName(code).toLowerCase();
    return code.toLowerCase().includes(q) || name.includes(q);
  });
});

type Row = {
  code: string;
  name: string;
  last: number | null;
  chgAbs: number | null;
  chgPct: number | null;
  dir: "" | "chg-up" | "chg-down" | "chg-flat";
  vol: number | null;
  high: number | null;
  low: number | null;
  ampPct: number | null;
  isMain: boolean;
};

const rows = computed<Row[]>(() =>
  filteredCodes.value.map((code) => {
    const key = code.toLowerCase();
    const q: Tick | undefined = quotes.value[key];
    const base = sessionBase[key];
    const hi = sessionHigh[key] ?? null;
    const lo = sessionLow[key] ?? null;
    const chg = sessionChange(q?.last, base);
    let ampPct: number | null = null;
    if (hi != null && lo != null && base != null && base !== 0) {
      ampPct = ((hi - lo) / base) * 100;
    }
    return {
      code,
      name: instrumentName(code),
      last: q?.last ?? null,
      chgAbs: chg.abs,
      chgPct: chg.pct,
      dir: chg.dir,
      vol: q?.vol ?? null,
      high: hi,
      low: lo,
      ampPct,
      isMain: isMainInstrument(code, displayCornMain.value),
    };
  }),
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
    name: ROUTE_NAME,
    query: code ? { inst: code } : {},
  });
}

function selectInst(code: string) {
  const next = normalizeInstCode(code);
  selectedInst.value = next;
  if (next) touch(next);
  syncUrl(next);
}

function ensureSelection() {
  const q =
    typeof route.query.inst === "string"
      ? normalizeInstCode(route.query.inst)
      : "";
  if (q) {
    selectedInst.value = q;
    touch(q);
    return;
  }
  if (
    selectedInst.value &&
    sourceCodes.value.some(
      (c) => c.toLowerCase() === selectedInst.value.toLowerCase(),
    )
  ) {
    return;
  }
  const next =
    sourceCodes.value[0] ||
    watchlist.value[0] ||
    cornMain.value ||
    FALLBACK_CORN_MAIN;
  selectedInst.value = next;
  if (next) touch(next);
  syncUrl(next);
}

function onAddFromSearch() {
  const code = query.value.trim();
  if (!code) return;
  const result = add(code);
  if (!result.ok) {
    showToast(result.reason || "添加失败");
    return;
  }
  tab.value = "watch";
  selectInst(normalizeInstCode(code));
  query.value = "";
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
  tab.value = "watch";
  selectInst(watchlist.value[0] || cornMain.value);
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
      touch(selectedInst.value);
    }
  },
);

watch(watchlist, () => {
  if (!hydrated.value) return;
  if (tab.value !== "watch") return;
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
  if (!selectedInst.value) selectInst(watchlist.value[0]);
});

watch(tab, () => {
  ensureSelection();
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
  <div class="page wl-page">
    <main class="content wl">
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

      <div class="wl-grid">
        <section class="wl-main">
          <header class="wl-toolbar">
            <div class="wl-tabs" role="tablist" aria-label="自选列表">
              <button
                type="button"
                role="tab"
                class="wl-tab"
                :class="{ active: tab === 'watch' }"
                :aria-selected="tab === 'watch'"
                @click="tab = 'watch'"
              >
                自选
              </button>
              <button
                type="button"
                role="tab"
                class="wl-tab"
                :class="{ active: tab === 'recent' }"
                :aria-selected="tab === 'recent'"
                @click="tab = 'recent'"
              >
                最近浏览
              </button>
            </div>

            <div class="wl-tools">
              <label class="wl-search">
                <span class="sr-only">搜索合约</span>
                <input
                  v-model="query"
                  type="search"
                  placeholder="代码 / 名称"
                  autocomplete="off"
                  @keydown.enter.prevent="onAddFromSearch"
                />
              </label>
              <button
                v-if="tab === 'watch' && query.trim()"
                type="button"
                class="wl-btn"
                @click="onAddFromSearch"
              >
                添加
              </button>
              <button
                v-if="tab === 'watch'"
                type="button"
                class="wl-btn ghost"
                title="恢复默认自选"
                @click="onRestoreDefault"
              >
                默认
              </button>
            </div>
          </header>

          <div class="wl-table-wrap" :class="{ 'is-stale': stale }">
            <div v-if="bootLoading" class="wl-empty">加载中…</div>
            <div
              v-else-if="!rows.length"
              class="wl-empty"
            >
              <p v-if="tab === 'watch'">
                暂无自选。在上方输入合约代码后回车添加。
              </p>
              <p v-else>暂无最近浏览。点击自选行后会出现在这里。</p>
            </div>
            <table v-else class="wl-table">
              <thead>
                <tr>
                  <th class="col-idx">#</th>
                  <th class="col-code">代码</th>
                  <th class="col-name">名称</th>
                  <th class="num">涨跌幅%</th>
                  <th class="num">最新价</th>
                  <th class="num">涨跌</th>
                  <th class="num muted">主力净额</th>
                  <th class="num muted">主力净量</th>
                  <th class="num muted">量比</th>
                  <th class="num muted">1分钟涨速</th>
                  <th class="num muted">总市值</th>
                  <th class="num muted">流通市值</th>
                  <th class="num muted">净利润</th>
                  <th class="num">成交额</th>
                  <th class="num muted">换手%</th>
                  <th class="num">振幅%</th>
                  <th class="num muted">市盈率</th>
                  <th class="num">最高</th>
                  <th class="num">最低</th>
                  <th v-if="tab === 'watch'" class="col-act" />
                </tr>
              </thead>
              <tbody>
                <tr
                  v-for="(row, i) in rows"
                  :key="row.code"
                  :class="{
                    selected:
                      row.code.toLowerCase() ===
                      selectedInst.toLowerCase(),
                  }"
                  @click="selectInst(row.code)"
                >
                  <td class="col-idx">{{ i + 1 }}</td>
                  <td class="col-code">{{ row.code }}</td>
                  <td class="col-name">
                    <span class="name-txt">{{ row.name }}</span>
                    <span v-if="row.isMain" class="badge-main">主</span>
                    <span
                      v-else-if="has(row.code)"
                      class="badge-star"
                      title="已在自选"
                      >★</span
                    >
                  </td>
                  <td class="num" :class="row.dir">
                    {{ formatPct(row.chgPct) }}
                  </td>
                  <td class="num" :class="row.dir">
                    {{ formatPrice(row.last) }}
                  </td>
                  <td class="num" :class="row.dir">
                    {{ formatSigned(row.chgAbs) }}
                  </td>
                  <td class="num muted">—</td>
                  <td class="num muted">—</td>
                  <td class="num muted">—</td>
                  <td class="num muted">—</td>
                  <td class="num muted">—</td>
                  <td class="num muted">—</td>
                  <td class="num muted">—</td>
                  <td class="num">{{ formatVol(row.vol) }}</td>
                  <td class="num muted">—</td>
                  <td class="num">{{ formatPct(row.ampPct) }}</td>
                  <td class="num muted">—</td>
                  <td class="num">{{ formatPrice(row.high) }}</td>
                  <td class="num">{{ formatPrice(row.low) }}</td>
                  <td v-if="tab === 'watch'" class="col-act">
                    <button
                      type="button"
                      class="wl-x"
                      title="移除自选"
                      @click.stop="onRemove(row.code)"
                    >
                      ×
                    </button>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
        </section>

        <aside class="wl-charts">
          <section class="wl-pane pane-intraday">
            <header class="pane-head">
              <div class="pane-title">
                <span class="pane-name">{{ selectedName }}</span>
                <span v-if="selectedIsMain" class="badge-main">主连</span>
                <span class="pane-last" :class="selectedChg.dir">{{
                  formatPrice(selectedQuote?.last)
                }}</span>
                <span class="pane-chg" :class="selectedChg.dir">{{
                  formatSigned(selectedChg.abs)
                }}</span>
                <span class="pane-chg" :class="selectedChg.dir">{{
                  formatPct(selectedChg.pct)
                }}</span>
              </div>
              <div class="pane-tf" role="tablist" aria-label="上图周期">
                <button
                  v-for="tf in TIMEFRAMES"
                  :key="`intra-${tf.id}`"
                  type="button"
                  class="tf-chip"
                  :class="{ active: intraTf === tf.id }"
                  :aria-selected="intraTf === tf.id"
                  @click="setIntraTf(tf.id)"
                >
                  {{ tf.label }}
                </button>
              </div>
            </header>
            <IntradayAreaChart
              v-if="intraTf === 'tick'"
              :inst="selectedInst"
              :quote="selectedQuote"
              :ticks="tickTape"
              :price-series="selectedSeries"
            />
            <PriceChart
              v-else
              :inst="selectedInst"
              :quote="selectedQuote"
              :ticks="tickTape"
              :price-series="selectedSeries"
              :timeframe="intraTf"
            />
          </section>

          <section class="wl-pane pane-kline">
            <header class="pane-head">
              <div class="pane-title">
                <span class="pane-name">{{ selectedName }}</span>
                <span class="pane-last" :class="selectedChg.dir">{{
                  formatPrice(selectedQuote?.last)
                }}</span>
                <span class="pane-chg" :class="selectedChg.dir">{{
                  formatSigned(selectedChg.abs)
                }}</span>
                <span class="pane-chg" :class="selectedChg.dir">{{
                  formatPct(selectedChg.pct)
                }}</span>
              </div>
              <div class="pane-tf" role="tablist" aria-label="下图周期">
                <button
                  v-for="tf in TIMEFRAMES"
                  :key="`k-${tf.id}`"
                  type="button"
                  class="tf-chip"
                  :class="{ active: kTf === tf.id }"
                  :aria-selected="kTf === tf.id"
                  @click="setKTf(tf.id)"
                >
                  {{ tf.label }}
                </button>
              </div>
            </header>
            <IntradayAreaChart
              v-if="kTf === 'tick'"
              :inst="selectedInst"
              :quote="selectedQuote"
              :ticks="tickTape"
              :price-series="selectedSeries"
            />
            <PriceChart
              v-else
              :inst="selectedInst"
              :quote="selectedQuote"
              :ticks="tickTape"
              :price-series="selectedSeries"
              :timeframe="kTf"
            />
          </section>

          <section class="wl-pane pane-ind">
            <header class="pane-head pane-head-ind">
              <div class="pane-tf" role="tablist" aria-label="副图指标">
                <button
                  v-for="ind in INDICATORS"
                  :key="ind.id"
                  type="button"
                  class="tf-chip"
                  :class="{ active: indicator === ind.id }"
                  :aria-selected="indicator === ind.id"
                  @click="setIndicator(ind.id)"
                >
                  {{ ind.label }}
                </button>
              </div>
            </header>
            <MacdPane
              :inst="selectedInst"
              :quote="selectedQuote"
              :ticks="tickTape"
              :price-series="selectedSeries"
              :timeframe="kTf"
              :indicator="indicator"
            />
          </section>
        </aside>
      </div>

      <p v-if="toast" class="wl-toast" role="status">{{ toast }}</p>
    </main>
  </div>
</template>

<style scoped>
.wl-page {
  flex: 1;
  min-height: 0;
  width: 100%;
  display: flex;
  flex-direction: column;
}

.wl {
  box-sizing: border-box;
  width: 100%;
  flex: 1;
  min-height: 0;
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: 4px;
  max-width: none;
}

.wl-grid {
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(280px, 32%);
  gap: 0;
  align-items: stretch;
  flex: 1;
  min-height: 0;
  border: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  border-radius: var(--r-sm);
  overflow: hidden;
  background: var(--sunken);
}

.wl-main {
  display: flex;
  flex-direction: column;
  min-width: 0;
  min-height: 0;
  border-right: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  background: color-mix(in srgb, var(--surface) 94%, var(--sunken));
}

.wl-toolbar {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  padding: 6px 10px;
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  flex-shrink: 0;
}

.wl-tabs {
  display: flex;
  gap: 2px;
}

.wl-tab {
  appearance: none;
  border: none;
  background: transparent;
  color: var(--muted);
  font: inherit;
  font-size: 13px;
  font-weight: 650;
  padding: 4px 10px;
  border-radius: 6px;
  cursor: pointer;
}

.wl-tab.active {
  color: var(--ink);
  background: color-mix(in srgb, var(--ink) 8%, transparent);
}

.wl-tools {
  display: flex;
  align-items: center;
  gap: 6px;
}

.wl-search input {
  box-sizing: border-box;
  width: 160px;
  max-width: 36vw;
  height: 28px;
  padding: 0 10px;
  border-radius: 6px;
  border: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  background: var(--sunken);
  color: var(--ink);
  font: inherit;
  font-size: 12.5px;
}

.wl-search input:focus {
  outline: 1px solid color-mix(in srgb, var(--accent) 55%, transparent);
  border-color: color-mix(in srgb, var(--accent) 40%, var(--rule));
}

.wl-btn {
  appearance: none;
  height: 28px;
  padding: 0 10px;
  border-radius: 6px;
  border: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  background: color-mix(in srgb, var(--ink) 8%, transparent);
  color: var(--ink);
  font: inherit;
  font-size: 12px;
  font-weight: 650;
  cursor: pointer;
}

.wl-btn.ghost {
  background: transparent;
  color: var(--muted);
}

.wl-table-wrap {
  flex: 1;
  min-height: 0;
  overflow: auto;
}

.wl-table-wrap.is-stale {
  opacity: 0.85;
}

.wl-empty {
  padding: 28px 16px;
  color: var(--muted);
  font-size: 13px;
  text-align: center;
}

.wl-table {
  width: max-content;
  min-width: 100%;
  border-collapse: separate;
  border-spacing: 0;
  font-size: 12px;
}

.wl-table th,
.wl-table td {
  padding: 5px 8px;
  white-space: nowrap;
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 70%, transparent);
  font-variant-numeric: tabular-nums;
}

.wl-table th {
  position: sticky;
  top: 0;
  z-index: 1;
  background: color-mix(in srgb, var(--surface) 96%, var(--sunken));
  color: var(--faint);
  font-weight: 600;
  font-size: 11px;
  text-align: left;
}

.wl-table th.num,
.wl-table td.num {
  text-align: right;
  font-family: var(--font-code);
}

.wl-table th.muted,
.wl-table td.muted {
  color: var(--faint);
}

.wl-table tbody tr {
  cursor: pointer;
}

.wl-table tbody tr:hover {
  background: color-mix(in srgb, var(--ink) 5%, transparent);
}

.wl-table tbody tr.selected {
  background: color-mix(in srgb, var(--accent) 14%, transparent);
  box-shadow: inset 2px 0 0 var(--accent);
}

.col-idx {
  width: 28px;
  color: var(--faint);
  text-align: right !important;
}

.col-code {
  font-family: var(--font-code);
  font-weight: 650;
}

.col-name {
  min-width: 96px;
}

.name-txt {
  margin-right: 4px;
}

.badge-main {
  display: inline-block;
  margin-left: 2px;
  padding: 0 4px;
  border-radius: 3px;
  font-size: 10px;
  font-weight: 700;
  color: #e8c547;
  background: color-mix(in srgb, #e8c547 18%, transparent);
  vertical-align: middle;
}

.badge-star {
  color: #e8c547;
  font-size: 10px;
  margin-left: 2px;
}

.col-act {
  width: 28px;
  text-align: center;
}

.wl-x {
  appearance: none;
  border: none;
  background: transparent;
  color: var(--faint);
  font-size: 14px;
  line-height: 1;
  cursor: pointer;
  padding: 2px 4px;
  border-radius: 4px;
}

.wl-x:hover {
  color: var(--ink);
  background: color-mix(in srgb, var(--ink) 8%, transparent);
}

.chg-up {
  color: var(--down);
}

.chg-down {
  color: var(--up);
}

.chg-flat {
  color: var(--muted);
}

.wl-charts {
  display: flex;
  flex-direction: column;
  min-width: 0;
  min-height: 0;
  background: color-mix(in srgb, var(--surface) 88%, var(--sunken));
}

.wl-pane {
  min-height: 0;
  display: flex;
  flex-direction: column;
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
}

.wl-pane.pane-intraday {
  flex: 1.05 1 0;
}

.wl-pane.pane-kline {
  flex: 1.15 1 0;
}

.wl-pane.pane-ind {
  flex: 0.72 1 0;
}

.wl-pane:last-child {
  border-bottom: none;
}

.pane-head {
  flex-shrink: 0;
  padding: 4px 8px 2px;
  display: flex;
  flex-direction: column;
  gap: 2px;
}

.pane-head-ind {
  padding-bottom: 0;
}

.pane-title {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 6px;
  font-size: 12px;
  font-weight: 700;
  min-width: 0;
}

.pane-name {
  color: #e8c547;
}

.pane-last,
.pane-chg {
  font-family: var(--font-code);
  font-weight: 700;
}

.pane-tf {
  display: flex;
  flex-wrap: wrap;
  gap: 2px;
}

.tf-chip {
  appearance: none;
  border: none;
  background: transparent;
  color: var(--faint);
  font: inherit;
  font-size: 11px;
  font-weight: 650;
  padding: 2px 6px;
  border-radius: 4px;
  cursor: pointer;
}

.tf-chip.active {
  color: var(--ink);
  background: color-mix(in srgb, var(--ink) 10%, transparent);
}

.wl-pane :deep(.pc),
.wl-pane :deep(.ia),
.wl-pane :deep(.mp) {
  flex: 1;
  min-height: 0;
}

.wl-pane :deep(.pc-stage),
.wl-pane :deep(.ia-stage),
.wl-pane :deep(.mp-stage) {
  border: none;
  min-height: 0;
}

.wl-pane :deep(.pc-svg) {
  min-height: 120px;
}

.wl-pane :deep(.ia-svg) {
  min-height: 110px;
}

.wl-pane :deep(.mp-svg) {
  min-height: 88px;
}

.wl-toast {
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

.sr-only {
  position: absolute;
  width: 1px;
  height: 1px;
  padding: 0;
  margin: -1px;
  overflow: hidden;
  clip: rect(0, 0, 0, 0);
  white-space: nowrap;
  border: 0;
}

@media (max-width: 1099px) {
  .wl-grid {
    grid-template-columns: 1fr;
    flex: none;
  }

  .wl-main {
    border-right: none;
    border-bottom: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
    max-height: 420px;
  }

  .wl-charts {
    min-height: 620px;
  }
}
</style>
