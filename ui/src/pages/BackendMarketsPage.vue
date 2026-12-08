<script setup lang="ts">
import { computed, ref, watch } from "vue";
import { RouterLink } from "vue-router";
import { backendHomeNav } from "../components/nav/navConfig";
import { useMarketsWatchlist } from "../composables/useMarketsWatchlist";
import {
  DEMO_QUOTES,
  MARKET_PANELS,
  PANEL_TITLES,
  formatPrice,
  formatSigned,
  type MarketPanelId,
  type MarketQuote,
} from "../data/backend-markets-demo";

type FilterId = MarketPanelId | "all" | "watchlist";

const filter = ref<FilterId>("all");
const query = ref("");
const selectedId = ref(DEMO_QUOTES[0]?.id || "");
const { has: inWatchlist, toggle: toggleWatch, ids: watchIds } = useMarketsWatchlist();

const selected = computed(
  () => DEMO_QUOTES.find((q) => q.id === selectedId.value) || DEMO_QUOTES[0] || null,
);

const filtered = computed(() => {
  const q = query.value.trim().toLowerCase();
  return DEMO_QUOTES.filter((row) => {
    if (filter.value === "watchlist") {
      if (!watchIds.value.includes(row.id)) return false;
    } else if (filter.value !== "all" && row.panel !== filter.value) {
      return false;
    }
    if (!q) return true;
    return (
      row.symbol.toLowerCase().includes(q) ||
      row.name.toLowerCase().includes(q) ||
      (row.exchange || "").toLowerCase().includes(q)
    );
  });
});

const panelsToShow = computed(() => {
  if (filter.value === "all") {
    return (Object.keys(PANEL_TITLES) as MarketPanelId[]).filter((pid) =>
      filtered.value.some((r) => r.panel === pid),
    );
  }
  if (filter.value === "watchlist") return [] as MarketPanelId[];
  return filtered.value.length ? [filter.value] : [];
});

const watchlistRows = computed(() =>
  filtered.value.filter((r) => watchIds.value.includes(r.id)),
);

watch(filtered, (rows) => {
  if (!rows.length) return;
  if (!rows.some((r) => r.id === selectedId.value)) {
    selectedId.value = rows[0].id;
  }
});

function selectRow(row: MarketQuote) {
  selectedId.value = row.id;
}

function sparkPoints(row: MarketQuote): string {
  const w = 160;
  const h = 48;
  const pts = row.spark;
  if (!pts.length) return "";
  return pts
    .map((v, i) => {
      const x = (i / Math.max(1, pts.length - 1)) * w;
      const y = h - v * h;
      return `${x.toFixed(1)},${y.toFixed(1)}`;
    })
    .join(" ");
}

function chgClass(n: number) {
  if (n > 0) return "is-up";
  if (n < 0) return "is-down";
  return "is-flat";
}
</script>

<template>
  <div class="page">
    <main class="content backend-markets">
      <div class="mk-pane">
        <header class="mk-toolbar" aria-label="行情工具栏">
          <div class="mk-title-block">
            <p class="hero-kicker">量化平台演示 · 后台</p>
            <h1>行情</h1>
            <p class="mk-lede">
              多市场报价 · 自选 · 看图占位（演示数据；真实行情仍走
              <code>/ws/md</code>
              ）
            </p>
          </div>
          <div class="mk-tools">
            <label class="mk-search">
              <span class="sr-only">搜索合约</span>
              <input
                v-model="query"
                type="search"
                placeholder="搜索代码 / 名称…"
                autocomplete="off"
              />
            </label>
            <div class="mk-filters" role="tablist" aria-label="面板筛选">
              <button
                v-for="p in MARKET_PANELS"
                :key="p.id"
                type="button"
                role="tab"
                class="mk-chip"
                :class="{ 'is-active': filter === p.id }"
                :aria-selected="filter === p.id"
                @click="filter = p.id"
              >
                {{ p.label }}
                <span v-if="p.id === 'watchlist'" class="mk-count">{{ watchIds.length }}</span>
              </button>
            </div>
            <span class="mk-badge" title="本页为演示报价，非 CTP 实盘推送">DEMO</span>
          </div>
        </header>

        <div class="mk-board">
          <section class="mk-quotes" aria-label="报价面板">
            <template v-if="filter === 'watchlist'">
              <article class="mk-panel">
                <header class="mk-panel-head">
                  <h2>自选</h2>
                  <span class="mk-panel-meta">{{ watchlistRows.length }} 条</span>
                </header>
                <p v-if="!watchlistRows.length" class="mk-empty">
                  尚未加入自选。在任意报价行点击星标即可收藏（本机持久化）。
                </p>
                <div v-else class="mk-table-wrap">
                  <table class="mk-table">
                    <thead>
                      <tr>
                        <th class="col-star" scope="col"></th>
                        <th scope="col">NAME</th>
                        <th class="num" scope="col">LAST</th>
                        <th class="num" scope="col">CHG</th>
                        <th class="num" scope="col">CHG%</th>
                        <th class="num" scope="col">HIGH</th>
                        <th class="num" scope="col">LOW</th>
                      </tr>
                    </thead>
                    <tbody>
                      <tr
                        v-for="row in watchlistRows"
                        :key="row.id"
                        :class="{ 'is-selected': selectedId === row.id }"
                        tabindex="0"
                        @click="selectRow(row)"
                        @keydown.enter.prevent="selectRow(row)"
                      >
                        <td class="col-star">
                          <button
                            type="button"
                            class="star-btn is-on"
                            :aria-label="`移出自选 ${row.symbol}`"
                            @click.stop="toggleWatch(row.id)"
                          >
                            ★
                          </button>
                        </td>
                        <td>
                          <div class="name-cell">
                            <strong>{{ row.symbol }}</strong>
                            <span>{{ row.name }}</span>
                          </div>
                        </td>
                        <td class="num mono">{{ formatPrice(row.last, row.symbol) }}</td>
                        <td class="num mono" :class="chgClass(row.chg)">
                          {{ formatSigned(row.chg) }}
                        </td>
                        <td class="num mono" :class="chgClass(row.chgPct)">
                          {{ formatSigned(row.chgPct) }}%
                        </td>
                        <td class="num mono">{{ formatPrice(row.high, row.symbol) }}</td>
                        <td class="num mono">{{ formatPrice(row.low, row.symbol) }}</td>
                      </tr>
                    </tbody>
                  </table>
                </div>
              </article>
            </template>

            <template v-else>
              <p v-if="!filtered.length" class="mk-empty">无匹配合约。试试清空搜索或换筛选。</p>
              <article
                v-for="pid in panelsToShow"
                :key="pid"
                class="mk-panel"
              >
                <header class="mk-panel-head">
                  <h2>{{ PANEL_TITLES[pid] }}</h2>
                  <span class="mk-panel-meta">
                    {{ filtered.filter((r) => r.panel === pid).length }} 条
                  </span>
                </header>
                <div class="mk-table-wrap">
                  <table class="mk-table">
                    <thead>
                      <tr>
                        <th class="col-star" scope="col"></th>
                        <th scope="col">NAME</th>
                        <th class="num" scope="col">LAST</th>
                        <th class="num" scope="col">CHG</th>
                        <th class="num" scope="col">CHG%</th>
                        <th class="num" scope="col">HIGH</th>
                        <th class="num" scope="col">LOW</th>
                      </tr>
                    </thead>
                    <tbody>
                      <tr
                        v-for="row in filtered.filter((r) => r.panel === pid)"
                        :key="row.id"
                        :class="{ 'is-selected': selectedId === row.id }"
                        tabindex="0"
                        @click="selectRow(row)"
                        @keydown.enter.prevent="selectRow(row)"
                      >
                        <td class="col-star">
                          <button
                            type="button"
                            class="star-btn"
                            :class="{ 'is-on': inWatchlist(row.id) }"
                            :aria-label="
                              inWatchlist(row.id)
                                ? `移出自选 ${row.symbol}`
                                : `加入自选 ${row.symbol}`
                            "
                            @click.stop="toggleWatch(row.id)"
                          >
                            {{ inWatchlist(row.id) ? "★" : "☆" }}
                          </button>
                        </td>
                        <td>
                          <div class="name-cell">
                            <strong>{{ row.symbol }}</strong>
                            <span>{{ row.name }}</span>
                          </div>
                        </td>
                        <td class="num mono">{{ formatPrice(row.last, row.symbol) }}</td>
                        <td class="num mono" :class="chgClass(row.chg)">
                          {{ formatSigned(row.chg) }}
                        </td>
                        <td class="num mono" :class="chgClass(row.chgPct)">
                          {{ formatSigned(row.chgPct) }}%
                        </td>
                        <td class="num mono">{{ formatPrice(row.high, row.symbol) }}</td>
                        <td class="num mono">{{ formatPrice(row.low, row.symbol) }}</td>
                      </tr>
                    </tbody>
                  </table>
                </div>
              </article>
            </template>
          </section>

          <aside class="mk-chart" aria-label="看图区">
            <header class="mk-chart-head">
              <div>
                <p class="mk-chart-kicker">CHART</p>
                <h2 v-if="selected">{{ selected.symbol }}</h2>
                <p v-if="selected" class="mk-chart-sub">
                  {{ selected.name }}
                  <template v-if="selected.exchange"> · {{ selected.exchange }}</template>
                </p>
              </div>
              <button
                v-if="selected"
                type="button"
                class="star-btn chart-star"
                :class="{ 'is-on': inWatchlist(selected.id) }"
                :aria-label="inWatchlist(selected.id) ? '移出自选' : '加入自选'"
                @click="toggleWatch(selected.id)"
              >
                {{ inWatchlist(selected.id) ? "★ 自选" : "☆ 自选" }}
              </button>
            </header>

            <div v-if="selected" class="mk-chart-body">
              <div class="mk-last" :class="chgClass(selected.chg)">
                <span class="mk-last-price mono">{{
                  formatPrice(selected.last, selected.symbol)
                }}</span>
                <span class="mk-last-chg mono">
                  {{ formatSigned(selected.chg) }}
                  （{{ formatSigned(selected.chgPct) }}%）
                </span>
              </div>

              <svg
                class="mk-spark"
                viewBox="0 0 160 48"
                role="img"
                :aria-label="`${selected.symbol} 演示走势`"
              >
                <polyline
                  fill="none"
                  stroke-width="1.75"
                  stroke-linecap="round"
                  stroke-linejoin="round"
                  :points="sparkPoints(selected)"
                  :class="chgClass(selected.chg)"
                />
              </svg>

              <dl class="mk-stats">
                <div>
                  <dt>HIGH</dt>
                  <dd class="mono">{{ formatPrice(selected.high, selected.symbol) }}</dd>
                </div>
                <div>
                  <dt>LOW</dt>
                  <dd class="mono">{{ formatPrice(selected.low, selected.symbol) }}</dd>
                </div>
                <div>
                  <dt>PANEL</dt>
                  <dd>{{ PANEL_TITLES[selected.panel] }}</dd>
                </div>
              </dl>

              <div class="mk-placeholder">
                <p>K 线 / 深度图占位</p>
                <p class="mk-placeholder-note">
                  真盘接入后可挂 TradingView 或本站 canvas；当前仅演示 sparkline。
                </p>
              </div>
            </div>
            <p v-else class="mk-empty">选择左侧合约查看看图区。</p>
          </aside>
        </div>

        <p class="mk-back">
          <RouterLink :to="{ name: backendHomeNav.routeName || 'backend-home' }"
            >← 返回工作台</RouterLink
          >
        </p>
      </div>
    </main>
  </div>
</template>

<style scoped>
.backend-markets {
  flex: 1;
  min-height: 0;
  width: 100%;
}

.mk-pane {
  box-sizing: border-box;
  width: 100%;
  min-height: 100%;
  flex: 1;
  display: flex;
  flex-direction: column;
  gap: 14px;
  padding: 14px var(--gutter) 20px;
  background:
    radial-gradient(1200px 420px at 12% -10%, color-mix(in srgb, var(--accent-soft) 55%, transparent), transparent 60%),
    linear-gradient(180deg, color-mix(in srgb, var(--sunken) 35%, var(--paper)) 0%, var(--paper) 42%);
}

.mk-toolbar {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-end;
  justify-content: space-between;
  gap: 12px 20px;
}

.mk-title-block h1 {
  font-family: var(--font-display);
  font-size: clamp(1.45rem, 2.2vw, 1.85rem);
  letter-spacing: -0.02em;
  margin: 4px 0 6px;
}

.mk-lede {
  margin: 0;
  color: var(--ink-2);
  font-size: 13px;
  line-height: 1.45;
}

.mk-lede code {
  font-family: var(--font-code);
  font-size: 12px;
  background: var(--code-bg);
  padding: 1px 5px;
  border-radius: 4px;
}

.mk-tools {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 10px;
}

.mk-search input {
  box-sizing: border-box;
  width: min(240px, 72vw);
  height: 34px;
  border: 1px solid var(--rule-strong);
  border-radius: var(--r-sm);
  background: var(--surface);
  color: var(--ink);
  padding: 0 10px;
  font: 13px/1.2 var(--font-ui);
}

.mk-search input:focus {
  outline: 2px solid color-mix(in srgb, var(--accent) 45%, transparent);
  outline-offset: 1px;
}

.mk-filters {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
}

.mk-chip {
  appearance: none;
  border: 1px solid var(--rule);
  background: color-mix(in srgb, var(--surface) 88%, var(--sunken));
  color: var(--ink-2);
  font: 600 12px/1 var(--font-ui);
  letter-spacing: 0.02em;
  padding: 8px 11px;
  border-radius: var(--r-sm);
  cursor: pointer;
  transition: background 160ms var(--ease), border-color 160ms var(--ease), color 160ms var(--ease);
}

.mk-chip:hover {
  border-color: var(--rule-strong);
  color: var(--ink);
}

.mk-chip.is-active {
  background: var(--accent-soft);
  border-color: color-mix(in srgb, var(--accent) 40%, var(--rule));
  color: var(--accent);
}

.mk-count {
  margin-left: 4px;
  font-variant-numeric: tabular-nums;
  opacity: 0.8;
}

.mk-badge {
  font: 700 10px/1 var(--font-code);
  letter-spacing: 0.08em;
  color: var(--warn);
  border: 1px solid color-mix(in srgb, var(--warn) 40%, var(--rule));
  background: var(--warn-soft);
  padding: 6px 8px;
  border-radius: 4px;
}

.mk-board {
  flex: 1 1 auto;
  min-height: 0;
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(260px, 340px);
  gap: 12px;
  align-items: stretch;
}

.mk-quotes {
  min-width: 0;
  min-height: 0;
  display: grid;
  gap: 10px;
  align-content: start;
  overflow: auto;
}

.mk-panel {
  border: 1px solid color-mix(in srgb, var(--rule) 88%, transparent);
  border-radius: var(--r-md);
  background: color-mix(in srgb, var(--surface) 92%, var(--sunken));
  overflow: hidden;
  animation: mk-in 280ms var(--ease) both;
}

.mk-panel-head {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 8px;
  padding: 10px 12px 8px;
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 75%, transparent);
  background: color-mix(in srgb, var(--sunken) 40%, var(--surface));
}

.mk-panel-head h2 {
  margin: 0;
  font-size: 12px;
  font-weight: 750;
  letter-spacing: 0.04em;
  text-transform: uppercase;
}

.mk-panel-meta {
  font-size: 11px;
  color: var(--muted);
  font-variant-numeric: tabular-nums;
}

.mk-table-wrap {
  overflow-x: auto;
}

.mk-table {
  width: 100%;
  border-collapse: collapse;
  font-size: 12.5px;
}

.mk-table th,
.mk-table td {
  padding: 7px 10px;
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 70%, transparent);
  white-space: nowrap;
}

.mk-table th {
  text-align: left;
  font-size: 10.5px;
  letter-spacing: 0.06em;
  color: var(--muted);
  font-weight: 700;
}

.mk-table th.num,
.mk-table td.num {
  text-align: right;
  font-variant-numeric: tabular-nums;
}

.mk-table tbody tr {
  cursor: pointer;
  transition: background 140ms var(--ease);
}

.mk-table tbody tr:hover {
  background: color-mix(in srgb, var(--accent-soft) 35%, transparent);
}

.mk-table tbody tr.is-selected {
  background: color-mix(in srgb, var(--accent-soft) 70%, transparent);
  box-shadow: inset 3px 0 0 var(--accent);
}

.col-star {
  width: 28px;
  padding-left: 8px !important;
  padding-right: 0 !important;
}

.name-cell {
  display: flex;
  flex-direction: column;
  gap: 1px;
  min-width: 120px;
}

.name-cell strong {
  font-family: var(--font-code);
  font-size: 12.5px;
  font-weight: 650;
}

.name-cell span {
  color: var(--muted);
  font-size: 11px;
}

.mono {
  font-family: var(--font-code);
}

.is-up {
  color: var(--up);
}

.is-down {
  color: var(--down);
}

.is-flat {
  color: var(--muted);
}

.star-btn {
  appearance: none;
  border: 0;
  background: transparent;
  color: var(--faint);
  cursor: pointer;
  font-size: 14px;
  line-height: 1;
  padding: 2px;
}

.star-btn.is-on {
  color: var(--warn);
}

.chart-star {
  border: 1px solid var(--rule);
  border-radius: var(--r-sm);
  padding: 6px 10px;
  font: 600 12px/1 var(--font-ui);
  color: var(--ink-2);
  background: var(--surface);
}

.chart-star.is-on {
  color: var(--warn);
  border-color: color-mix(in srgb, var(--warn) 35%, var(--rule));
  background: var(--warn-soft);
}

.mk-chart {
  min-height: 280px;
  border: 1px solid color-mix(in srgb, var(--rule) 88%, transparent);
  border-radius: var(--r-md);
  background: color-mix(in srgb, var(--surface) 94%, var(--sunken));
  padding: 14px;
  display: flex;
  flex-direction: column;
  gap: 12px;
  position: sticky;
  top: 0;
  align-self: start;
  animation: mk-in 320ms var(--ease) both;
}

.mk-chart-head {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  gap: 10px;
}

.mk-chart-kicker {
  margin: 0;
  font: 700 10px/1 var(--font-code);
  letter-spacing: 0.12em;
  color: var(--muted);
}

.mk-chart-head h2 {
  margin: 6px 0 4px;
  font-family: var(--font-code);
  font-size: 1.25rem;
  letter-spacing: -0.02em;
}

.mk-chart-sub {
  margin: 0;
  color: var(--ink-2);
  font-size: 12.5px;
}

.mk-last {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 8px 12px;
}

.mk-last-price {
  font-size: 1.55rem;
  font-weight: 700;
  letter-spacing: -0.02em;
}

.mk-last-chg {
  font-size: 13px;
  font-weight: 600;
}

.mk-spark {
  width: 100%;
  height: 56px;
  display: block;
}

.mk-spark polyline.is-up {
  stroke: var(--up);
}

.mk-spark polyline.is-down {
  stroke: var(--down);
}

.mk-spark polyline.is-flat {
  stroke: var(--muted);
}

.mk-stats {
  margin: 0;
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 8px;
}

.mk-stats > div {
  border: 1px solid color-mix(in srgb, var(--rule) 75%, transparent);
  border-radius: var(--r-sm);
  padding: 8px 9px;
  background: color-mix(in srgb, var(--sunken) 30%, var(--surface));
}

.mk-stats dt {
  font-size: 10px;
  letter-spacing: 0.06em;
  color: var(--muted);
  font-weight: 700;
}

.mk-stats dd {
  margin: 4px 0 0;
  font-size: 13px;
  font-weight: 650;
}

.mk-placeholder {
  flex: 1;
  min-height: 120px;
  border: 1px dashed color-mix(in srgb, var(--rule) 90%, transparent);
  border-radius: var(--r-md);
  display: grid;
  place-content: center;
  text-align: center;
  gap: 6px;
  padding: 16px;
  background:
    repeating-linear-gradient(
      -28deg,
      transparent,
      transparent 10px,
      color-mix(in srgb, var(--rule) 35%, transparent) 10px,
      color-mix(in srgb, var(--rule) 35%, transparent) 11px
    );
}

.mk-placeholder p {
  margin: 0;
  font-weight: 650;
  font-size: 13px;
}

.mk-placeholder-note {
  color: var(--muted) !important;
  font-weight: 500 !important;
  font-size: 12px !important;
  max-width: 28ch;
  justify-self: center;
}

.mk-empty {
  margin: 0;
  padding: 18px 14px;
  color: var(--muted);
  font-size: 13px;
  line-height: 1.5;
}

.mk-back {
  margin: 0;
  font-size: 13px;
}

.mk-back a {
  color: var(--accent);
  text-decoration: none;
  font-weight: 600;
}

.mk-back a:hover {
  text-decoration: underline;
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

@keyframes mk-in {
  from {
    opacity: 0;
    transform: translateY(6px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}

@media (max-width: 1100px) {
  .mk-board {
    grid-template-columns: 1fr;
  }

  .mk-chart {
    position: static;
  }
}

@media (prefers-reduced-motion: reduce) {
  .mk-panel,
  .mk-chart {
    animation: none;
  }

  .mk-chip,
  .mk-table tbody tr {
    transition: none;
  }
}
</style>
