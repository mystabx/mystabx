<script setup lang="ts">
import { computed, ref } from "vue";
import type { Tick } from "../../api/types";
import {
  EXCHANGE_LABELS,
  EXCHANGE_ORDER,
  allInstrumentStubs,
  instrumentName,
  resolveExchange,
  type ExchangeId,
} from "../../data/instruments.stub";
import { formatChange, formatPrice, formatVol, tickDir } from "./format";
import MiniSpark from "./MiniSpark.vue";

const props = defineProps<{
  watchlist: string[];
  selectedInst: string;
  quotes: Record<string, Tick>;
  cornMain: string;
  stale: boolean;
  loading: boolean;
  sparkOf: (inst: string) => number[];
  openOf: (inst: string) => number | null;
}>();

const emit = defineEmits<{
  select: [code: string];
  add: [code: string];
  remove: [code: string];
  move: [code: string, dir: "top" | "up" | "down"];
  "restore-default": [];
}>();

type TabId = "watch" | "market";

const tab = ref<TabId>("watch");
const query = ref("");
const addOpen = ref(false);
const addInput = ref("");
const addHint = ref("");
const menuFor = ref<string | null>(null);
const collapsed = ref<Record<string, boolean>>({});

type Group = { exchange: ExchangeId; label: string; codes: string[] };

const filteredWatchlist = computed(() => {
  const q = query.value.trim().toLowerCase();
  if (!q) return props.watchlist;
  return props.watchlist.filter((code) => {
    const name = instrumentName(code).toLowerCase();
    return code.toLowerCase().includes(q) || name.includes(q);
  });
});

const marketCodes = computed(() => {
  const q = query.value.trim().toLowerCase();
  const stubs = allInstrumentStubs();
  const filtered = q
    ? stubs.filter(
        (s) =>
          s.code.toLowerCase().includes(q) || s.name.toLowerCase().includes(q),
      )
    : stubs;
  return filtered.map((s) => s.code);
});

const activeCodes = computed(() =>
  tab.value === "watch" ? filteredWatchlist.value : marketCodes.value,
);

const groups = computed<Group[]>(() => {
  const map = new Map<ExchangeId, string[]>();
  for (const code of activeCodes.value) {
    const ex = resolveExchange(code);
    const list = map.get(ex) || [];
    list.push(code);
    map.set(ex, list);
  }
  return EXCHANGE_ORDER.filter((ex) => map.has(ex)).map((ex) => ({
    exchange: ex,
    label: EXCHANGE_LABELS[ex],
    codes: map.get(ex) || [],
  }));
});

const showAddFromSearch = computed(() => {
  if (tab.value !== "watch") return false;
  const q = query.value.trim();
  if (!q) return false;
  if (filteredWatchlist.value.length > 0) return false;
  const already = props.watchlist.some(
    (c) => c.toLowerCase() === q.toLowerCase(),
  );
  return !already;
});

function toggleGroup(ex: string) {
  collapsed.value = { ...collapsed.value, [ex]: !collapsed.value[ex] };
}

function isMain(code: string) {
  return (
    props.cornMain && code.toLowerCase() === props.cornMain.toLowerCase()
  );
}

function quoteOf(code: string): Tick | undefined {
  return props.quotes[code.toLowerCase()];
}

function chgOf(code: string) {
  const q = quoteOf(code);
  return formatChange(q?.last, props.openOf(code));
}

function sparkDir(code: string) {
  const pts = props.sparkOf(code);
  if (pts.length < 2) return "" as const;
  return tickDir(pts[pts.length - 1], pts[0]);
}

function onAddSubmit() {
  const code = addInput.value.trim();
  if (!code) {
    addHint.value = "请输入合约代码";
    return;
  }
  emit("add", code);
  addInput.value = "";
  addHint.value = "";
  addOpen.value = false;
  tab.value = "watch";
}

function onAddFromSearch() {
  emit("add", query.value.trim());
  query.value = "";
  tab.value = "watch";
}

function openMenu(code: string, ev: MouseEvent) {
  ev.stopPropagation();
  menuFor.value = menuFor.value === code ? null : code;
}

function runMove(code: string, dir: "top" | "up" | "down") {
  emit("move", code, dir);
  menuFor.value = null;
}

function runRemove(code: string) {
  emit("remove", code);
  menuFor.value = null;
}

function onRowClick(code: string) {
  emit("select", code);
  if (tab.value === "market" && !props.watchlist.some((c) => c.toLowerCase() === code.toLowerCase())) {
    /* temporary select via parent deep-link path */
  }
}
</script>

<template>
  <aside class="wl" :class="{ 'is-stale': stale }">
    <div class="wl-tabs" role="tablist">
      <button
        type="button"
        role="tab"
        class="wl-tab"
        :aria-selected="tab === 'watch'"
        :class="{ active: tab === 'watch' }"
        @click="tab = 'watch'"
      >
        自选
      </button>
      <button
        type="button"
        role="tab"
        class="wl-tab"
        :aria-selected="tab === 'market'"
        :class="{ active: tab === 'market' }"
        @click="tab = 'market'"
      >
        行情
      </button>
    </div>

    <div class="wl-search">
      <input
        v-model="query"
        type="search"
        placeholder="搜索 代码/名称"
        aria-label="搜索合约"
        autocomplete="off"
      />
    </div>

    <div class="wl-cols" aria-hidden="true">
      <span class="c-name">名称/代码</span>
      <span class="c-spark">走势</span>
      <span class="c-last">最新</span>
      <span class="c-chg">涨跌幅</span>
      <span class="c-vol">量</span>
    </div>

    <div v-if="loading" class="wl-skel" aria-hidden="true">
      <div class="skel-row" /><div class="skel-row" /><div class="skel-row" />
    </div>

    <div v-else-if="tab === 'watch' && !watchlist.length" class="wl-empty">
      <p>暂无自选</p>
      <button type="button" class="wl-link" @click="addOpen = true">+ 添加自选</button>
      <button type="button" class="wl-link" @click="emit('restore-default')">
        恢复默认主力
      </button>
    </div>

    <template v-else>
      <p v-if="showAddFromSearch" class="wl-add-suggest">
        <button type="button" class="wl-link" @click="onAddFromSearch">
          添加「{{ query.trim() }}」为自选
        </button>
      </p>

      <div v-else-if="query.trim() && !activeCodes.length" class="wl-empty tiny">
        无匹配合约
      </div>

      <div class="wl-groups">
        <section v-for="g in groups" :key="g.exchange" class="wl-group">
          <button
            type="button"
            class="wl-group-head"
            @click="toggleGroup(g.exchange)"
          >
            <span>{{ g.label }}</span>
            <span class="wl-chev" :class="{ closed: collapsed[g.exchange] }">▾</span>
          </button>
          <ul v-show="!collapsed[g.exchange]" class="wl-list">
            <li
              v-for="code in g.codes"
              :key="code"
              class="wl-row"
              :class="{ active: code.toLowerCase() === selectedInst.toLowerCase() }"
              @click="onRowClick(code)"
            >
              <div class="c-name">
                <span class="wl-name">
                  <span v-if="isMain(code)" class="wl-star" title="主力">★</span>
                  {{ instrumentName(code) }}
                </span>
                <span class="wl-code">{{ code }}</span>
              </div>
              <div class="c-spark">
                <MiniSpark :points="sparkOf(code)" :dir="sparkDir(code)" />
              </div>
              <span class="c-last" :class="chgOf(code).dir">
                {{ formatPrice(quoteOf(code)?.last) }}
              </span>
              <span class="c-chg" :class="chgOf(code).dir">
                {{ chgOf(code).pct }}
              </span>
              <span class="c-vol">{{ formatVol(quoteOf(code)?.vol) }}</span>
              <button
                v-if="tab === 'watch'"
                type="button"
                class="wl-more"
                aria-label="自选操作"
                @click="openMenu(code, $event)"
              >
                ···
              </button>
              <div v-if="menuFor === code" class="wl-menu" @click.stop>
                <button type="button" @click="runMove(code, 'top')">置顶</button>
                <button type="button" @click="runMove(code, 'up')">上移</button>
                <button type="button" @click="runMove(code, 'down')">下移</button>
                <button type="button" class="danger" @click="runRemove(code)">
                  删除
                </button>
              </div>
            </li>
          </ul>
        </section>
      </div>
    </template>

    <div class="wl-foot">
      <button
        v-if="!addOpen"
        type="button"
        class="wl-add-btn"
        @click="addOpen = true"
      >
        + 添加自选
      </button>
      <form v-else class="wl-add-form" @submit.prevent="onAddSubmit">
        <input
          v-model="addInput"
          type="text"
          placeholder="合约代码，回车添加"
          autofocus
          @keydown.esc="addOpen = false"
        />
        <button type="submit">添加</button>
      </form>
      <p v-if="addHint" class="wl-hint">{{ addHint }}</p>
    </div>
  </aside>
</template>

<style scoped>
.wl {
  display: flex;
  flex-direction: column;
  min-height: 0;
  border: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  border-radius: var(--r-md);
  background: color-mix(in srgb, var(--surface) 92%, var(--sunken));
  overflow: hidden;
}

.wl-tabs {
  display: grid;
  grid-template-columns: 1fr 1fr;
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 70%, transparent);
}

.wl-tab {
  border: none;
  background: transparent;
  color: var(--muted);
  font-size: 12.5px;
  font-weight: 650;
  padding: 9px 8px;
  cursor: pointer;
  font-family: var(--font-ui);
}

.wl-tab.active {
  color: var(--accent);
  box-shadow: inset 0 -2px 0 var(--accent);
  background: color-mix(in srgb, var(--accent-soft) 45%, transparent);
}

.wl-search {
  padding: 8px 8px 6px;
}

.wl-search input,
.wl-add-form input {
  width: 100%;
  border: 1px solid var(--rule);
  background: var(--surface);
  color: var(--ink);
  border-radius: var(--r-sm);
  padding: 5px 8px;
  font-size: 12px;
  font-family: var(--font-ui);
}

.wl-cols {
  display: grid;
  grid-template-columns: minmax(0, 1.35fr) 52px 52px 54px 40px;
  gap: 2px;
  padding: 2px 22px 4px 8px;
  font-size: 10.5px;
  color: var(--faint);
  font-weight: 600;
}

.wl-cols .c-last,
.wl-cols .c-chg,
.wl-cols .c-vol {
  text-align: right;
}

.wl-cols .c-spark {
  text-align: center;
}

.wl-groups {
  flex: 1;
  overflow: auto;
  padding: 0 0 6px;
}

.wl-group-head {
  width: 100%;
  display: flex;
  justify-content: space-between;
  align-items: center;
  border: none;
  background: transparent;
  color: var(--muted);
  font-size: 11px;
  font-weight: 650;
  padding: 6px 10px 3px;
  cursor: pointer;
  letter-spacing: 0.02em;
}

.wl-chev.closed {
  transform: rotate(-90deg);
}

.wl-list {
  list-style: none;
  margin: 0;
  padding: 0;
}

.wl-row {
  position: relative;
  display: grid;
  grid-template-columns: minmax(0, 1.35fr) 52px 52px 54px 40px;
  gap: 2px;
  align-items: center;
  padding: 5px 22px 5px 8px;
  cursor: pointer;
  font-size: 12px;
  border-left: 2px solid transparent;
}

.wl-row:hover {
  background: color-mix(in srgb, var(--accent-soft) 45%, transparent);
}

.wl-row.active {
  background: var(--accent-soft);
  border-left-color: var(--accent);
}

.c-name {
  min-width: 0;
  display: grid;
  gap: 1px;
}

.wl-name {
  font-weight: 650;
  color: var(--ink);
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-size: 12px;
}

.wl-star {
  color: var(--warn);
  font-size: 10px;
  margin-right: 1px;
}

.wl-code {
  font-family: var(--font-code);
  font-size: 10.5px;
  color: var(--faint);
  overflow: hidden;
  text-overflow: ellipsis;
}

.c-spark {
  display: flex;
  justify-content: center;
}

.c-last,
.c-chg,
.c-vol {
  font-variant-numeric: tabular-nums;
  font-family: var(--font-code);
  text-align: right;
  font-weight: 650;
  font-size: 11.5px;
  color: var(--ink-2);
}

.c-vol {
  color: var(--muted);
  font-weight: 550;
  font-size: 11px;
}

.c-last.chg-up,
.c-chg.chg-up {
  color: var(--down);
}

.c-last.chg-down,
.c-chg.chg-down {
  color: var(--up);
}

.wl-more {
  position: absolute;
  right: 2px;
  top: 50%;
  transform: translateY(-50%);
  border: none;
  background: transparent;
  color: var(--faint);
  cursor: pointer;
  padding: 0 4px;
  font-size: 11px;
  line-height: 1;
}

.wl-menu {
  position: absolute;
  right: 8px;
  top: 28px;
  z-index: 5;
  display: grid;
  min-width: 88px;
  border: 1px solid var(--rule);
  border-radius: var(--r-sm);
  background: var(--surface);
  box-shadow: var(--shadow-2);
  overflow: hidden;
}

.wl-menu button {
  border: none;
  background: transparent;
  text-align: left;
  padding: 7px 10px;
  font-size: 12px;
  color: var(--ink);
  cursor: pointer;
}

.wl-menu button:hover {
  background: var(--surface-2);
}

.wl-menu button.danger {
  color: var(--down);
}

.wl-foot {
  border-top: 1px solid color-mix(in srgb, var(--rule) 70%, transparent);
  padding: 8px 8px 9px;
}

.wl-add-btn {
  width: 100%;
  border: 1px dashed var(--rule-strong);
  background: transparent;
  color: var(--accent);
  border-radius: var(--r-sm);
  padding: 6px;
  font-size: 12px;
  font-weight: 650;
  cursor: pointer;
}

.wl-add-form {
  display: grid;
  grid-template-columns: 1fr auto;
  gap: 6px;
}

.wl-add-form button {
  border: 1px solid var(--accent);
  background: var(--accent);
  color: var(--accent-ink);
  border-radius: var(--r-sm);
  padding: 0 10px;
  font-size: 12px;
  font-weight: 650;
  cursor: pointer;
}

.wl-empty {
  padding: 24px 14px;
  text-align: center;
  color: var(--muted);
  font-size: 13px;
  display: grid;
  gap: 8px;
}

.wl-empty.tiny {
  padding: 12px;
}

.wl-link {
  border: none;
  background: transparent;
  color: var(--accent);
  font-weight: 650;
  cursor: pointer;
  font-size: 12.5px;
}

.wl-add-suggest {
  margin: 8px 12px;
  font-size: 12.5px;
}

.wl-hint {
  margin: 6px 0 0;
  font-size: 11.5px;
  color: var(--down);
}

.wl-skel {
  padding: 12px;
  display: grid;
  gap: 8px;
}

.skel-row {
  height: 28px;
  border-radius: 6px;
  background: linear-gradient(
    90deg,
    var(--sunken),
    var(--surface-2),
    var(--sunken)
  );
  background-size: 200% 100%;
  animation: skel 1.2s ease-in-out infinite;
}

.is-stale .c-last,
.is-stale .c-chg {
  opacity: 0.55;
}

@keyframes skel {
  0% {
    background-position: 100% 0;
  }
  100% {
    background-position: -100% 0;
  }
}

@media (max-width: 1099px) {
  .wl-cols,
  .wl-row {
    grid-template-columns: minmax(0, 1.4fr) 0 56px 56px 44px;
  }

  .wl-cols .c-spark,
  .wl-row .c-spark {
    display: none;
  }
}
</style>
