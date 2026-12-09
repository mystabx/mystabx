<script setup lang="ts">
import { computed, ref } from "vue";
import type { Tick } from "../../api/types";
import {
  EXCHANGE_LABELS,
  EXCHANGE_ORDER,
  instrumentName,
  mainInstrumentStubs,
  resolveExchange,
  type ExchangeId,
} from "../../data/instruments.stub";
import MiniSparkline from "./MiniSparkline.vue";
import {
  formatPct,
  formatPrice,
  sessionChange,
  tickDir,
} from "../../lib/format";

/** watch = 自选; all = 主连合约 catalog（原「数据」列表） */
const mode = defineModel<"watch" | "all">("mode", { default: "watch" });

const props = defineProps<{
  watchlist: string[];
  selectedInst: string;
  quotes: Record<string, Tick>;
  /** Per-inst chronological last prices for sparklines. */
  priceHistory: Record<string, number[]>;
  /** Session baseline last (first seen) for change %. */
  sessionBase: Record<string, number>;
  cornMain: string;
  stale: boolean;
  loading: boolean;
}>();

const emit = defineEmits<{
  select: [code: string];
  add: [code: string];
  remove: [code: string];
  move: [code: string, dir: "top" | "up" | "down"];
  "restore-default": [];
}>();

const query = ref("");
const addOpen = ref(false);
const addInput = ref("");
const addHint = ref("");
const menuFor = ref<string | null>(null);
const collapsed = ref<Record<string, boolean>>({});

type Group = { exchange: ExchangeId; label: string; codes: string[] };

const isAllMode = computed(() => mode.value === "all");

const filteredWatchlist = computed(() => {
  const q = query.value.trim().toLowerCase();
  if (!q) return props.watchlist;
  return props.watchlist.filter((code) => {
    const name = instrumentName(code).toLowerCase();
    return code.toLowerCase().includes(q) || name.includes(q);
  });
});

/** 主连-only catalog; corn code follows live cornMain. */
const mainCodes = computed(() => {
  const q = query.value.trim().toLowerCase();
  const stubs = mainInstrumentStubs({ cornMain: props.cornMain });
  const list = q
    ? stubs.filter(
        (s) =>
          s.code.toLowerCase().includes(q) || s.name.toLowerCase().includes(q),
      )
    : stubs;
  return list.map((s) => s.code);
});

const activeCodes = computed(() =>
  isAllMode.value ? mainCodes.value : filteredWatchlist.value,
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
  if (isAllMode.value) return false;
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

/** Chinese exchange name without trailing EN code (e.g. 「大商所 DCE」→「大商所」). */
function exchangeCn(g: Group) {
  if (g.exchange === "OTHER") return g.label;
  const trimmed = g.label.replace(/\s+[A-Z0-9]+$/, "").trim();
  return trimmed || g.label;
}

function isMain(code: string) {
  return (
    props.cornMain && code.toLowerCase() === props.cornMain.toLowerCase()
  );
}

function quoteOf(code: string): Tick | undefined {
  return props.quotes[code.toLowerCase()];
}

function sparkOf(code: string): number[] {
  return props.priceHistory[code.toLowerCase()] || [];
}

function changeOf(code: string) {
  const q = quoteOf(code);
  const base = props.sessionBase[code.toLowerCase()];
  return sessionChange(q?.last, base);
}

function rowDir(code: string) {
  const ch = changeOf(code);
  if (ch.dir) return ch.dir;
  const spark = sparkOf(code);
  if (spark.length >= 2) return tickDir(spark[spark.length - 1], spark[0]);
  return "" as const;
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
}

function onAddFromSearch() {
  emit("add", query.value.trim());
  query.value = "";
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
</script>

<template>
  <aside class="wl" :class="{ 'is-stale': stale, 'mode-all': isAllMode }">
    <div class="wl-tabs" role="tablist" aria-label="列表模式">
      <button
        type="button"
        role="tab"
        class="wl-tab"
        :class="{ active: !isAllMode }"
        :aria-selected="!isAllMode"
        @click="mode = 'watch'"
      >
        自选
      </button>
      <button
        type="button"
        role="tab"
        class="wl-tab"
        :class="{ active: isAllMode }"
        :aria-selected="isAllMode"
        @click="mode = 'all'"
      >
        主连
      </button>
    </div>

    <div class="wl-search">
      <input
        v-model="query"
        type="search"
        :placeholder="isAllMode ? '搜索主连合约' : '代码 / 名称'"
        :aria-label="isAllMode ? '搜索主连合约' : '搜索自选合约'"
        autocomplete="off"
      />
    </div>

    <div class="wl-cols" aria-hidden="true">
      <span>名称</span>
      <span>走势</span>
      <span>最新</span>
      <span>涨跌</span>
    </div>

    <div v-if="loading" class="wl-skel" aria-hidden="true">
      <div class="skel-row" /><div class="skel-row" /><div class="skel-row" />
    </div>

    <div v-else-if="!isAllMode && !watchlist.length" class="wl-empty">
      <p>暂无自选</p>
      <button type="button" class="wl-link" @click="addOpen = true">+ 添加自选</button>
      <button type="button" class="wl-link" @click="emit('restore-default')">
        恢复默认主连
      </button>
    </div>

    <template v-else>
      <p v-if="showAddFromSearch" class="wl-add-suggest">
        <button type="button" class="wl-link" @click="onAddFromSearch">
          添加「{{ query.trim() }}」为自选
        </button>
      </p>

      <div
        v-else-if="query.trim() && !activeCodes.length"
        class="wl-empty tiny"
      >
        无匹配合约
      </div>

      <div class="wl-groups">
        <section v-for="g in groups" :key="g.exchange" class="wl-group">
          <button
            type="button"
            class="wl-group-head"
            :aria-expanded="!collapsed[g.exchange]"
            @click="toggleGroup(g.exchange)"
          >
            <span class="wl-group-title">
              <span class="wl-group-name">{{ exchangeCn(g) }}</span>
              <span
                v-if="g.exchange !== 'OTHER'"
                class="wl-group-badge"
              >{{ g.exchange }}</span>
            </span>
            <span class="wl-chev" :class="{ closed: collapsed[g.exchange] }" aria-hidden="true">▾</span>
          </button>
          <ul v-show="!collapsed[g.exchange]" class="wl-list">
            <li
              v-for="code in g.codes"
              :key="code"
              class="wl-row"
              :class="{
                active: code.toLowerCase() === selectedInst.toLowerCase(),
              }"
              @click="emit('select', code)"
            >
              <div class="wl-name">
                <span class="wl-title">
                  {{ instrumentName(code) }}
                  <sup
                    v-if="!isAllMode && isMain(code)"
                    class="wl-main-mark"
                    title="主连"
                    aria-label="主连"
                    >主</sup
                  >
                </span>
                <span class="wl-code">{{ code }}</span>
              </div>
              <MiniSparkline
                :points="sparkOf(code)"
                :up="
                  rowDir(code) === 'chg-up'
                    ? true
                    : rowDir(code) === 'chg-down'
                      ? false
                      : null
                "
              />
              <span class="wl-last" :class="rowDir(code)">
                {{ formatPrice(quoteOf(code)?.last) }}
              </span>
              <span class="wl-pct" :class="rowDir(code)">
                {{ formatPct(changeOf(code).pct) }}
              </span>
              <button
                v-if="!isAllMode"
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

    <div v-if="!isAllMode" class="wl-foot">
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
  height: 100%;
  border: none;
  border-radius: 0;
  background: color-mix(in srgb, var(--surface) 92%, var(--sunken));
  overflow: hidden;
}

.wl-tabs {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 0;
  flex-shrink: 0;
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  background: color-mix(in srgb, var(--surface) 70%, var(--sunken));
}

.wl-tab {
  border: none;
  background: transparent;
  color: var(--muted);
  font-size: 11.5px;
  font-weight: 650;
  font-family: var(--font-ui);
  padding: 7px 6px 6px;
  cursor: pointer;
  border-bottom: 2px solid transparent;
  margin-bottom: -1px;
}

.wl-tab:hover {
  color: var(--ink);
}

.wl-tab.active {
  color: var(--ink);
  border-bottom-color: var(--accent);
}

.wl-search {
  padding: 6px 6px 4px;
  flex-shrink: 0;
}

.wl-search input,
.wl-add-form input {
  width: 100%;
  border: 1px solid var(--rule);
  background: var(--sunken);
  color: var(--ink);
  border-radius: 3px;
  padding: 4px 7px;
  font-size: 11.5px;
  font-family: var(--font-ui);
}

.wl-cols {
  display: grid;
  grid-template-columns: minmax(0, 1.15fr) 44px 46px 42px;
  gap: 2px;
  padding: 1px 22px 3px 8px;
  font-size: 9.5px;
  color: var(--faint);
  font-weight: 650;
  letter-spacing: 0.02em;
  flex-shrink: 0;
}

.wl-cols span:nth-child(n + 3) {
  text-align: right;
}

.wl-groups {
  flex: 1;
  overflow: auto;
  padding: 0 0 6px;
}

.wl-group + .wl-group {
  margin-top: 2px;
}

.wl-group-head {
  width: 100%;
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
  border: none;
  border-top: 1px solid color-mix(in srgb, var(--rule) 70%, transparent);
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 45%, transparent);
  background: color-mix(in srgb, var(--ink) 5.5%, var(--sunken));
  color: var(--ink-2);
  font-family: var(--font-ui);
  font-size: 11px;
  font-weight: 700;
  padding: 5px 8px;
  cursor: pointer;
  text-align: left;
}

.wl-group:first-child .wl-group-head {
  border-top-color: transparent;
}

.wl-group-head:hover {
  background: color-mix(in srgb, var(--ink) 8%, var(--sunken));
  color: var(--ink);
}

.wl-group-title {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  min-width: 0;
}

.wl-group-name {
  color: var(--ink);
  font-weight: 700;
  letter-spacing: 0.04em;
  line-height: 1.2;
}

.wl-group-badge {
  flex-shrink: 0;
  font-family: var(--font-code);
  font-size: 9px;
  font-weight: 650;
  letter-spacing: 0.08em;
  text-transform: uppercase;
  color: var(--faint);
  background: color-mix(in srgb, var(--ink) 7%, transparent);
  border: 1px solid color-mix(in srgb, var(--rule) 80%, transparent);
  border-radius: 2px;
  padding: 1px 4px 0;
  line-height: 1.35;
}

.wl-chev {
  flex-shrink: 0;
  color: var(--muted);
  font-size: 10px;
  line-height: 1;
  transition: transform 0.12s ease;
}

.wl-group-head:hover .wl-chev {
  color: var(--ink-2);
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
  grid-template-columns: minmax(0, 1.15fr) 44px 46px 42px 16px;
  gap: 2px;
  align-items: center;
  padding: 3px 4px 3px 6px;
  cursor: pointer;
  font-size: 11.5px;
  border-left: 2px solid transparent;
  min-height: 32px;
}

.mode-all .wl-cols {
  padding-right: 8px;
}

.mode-all .wl-row {
  grid-template-columns: minmax(0, 1.15fr) 44px 46px 42px;
  padding-right: 6px;
}

.wl-row:hover {
  background: color-mix(in srgb, var(--accent-soft) 45%, transparent);
}

.wl-row.active {
  background: color-mix(in srgb, var(--accent-soft) 85%, var(--surface-2));
  border-left-color: var(--accent);
}

.wl-name {
  display: grid;
  gap: 0;
  min-width: 0;
}

.wl-title {
  font-weight: 650;
  color: var(--ink);
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-size: 11.5px;
  line-height: 1.15;
}

.wl-main-mark {
  margin-left: 1px;
  font-size: 9px;
  font-weight: 700;
  line-height: 1;
  vertical-align: super;
  color: var(--warn);
}

.wl-code {
  font-family: var(--font-code);
  font-size: 10px;
  color: var(--faint);
  line-height: 1.2;
}

.wl-last,
.wl-pct {
  font-variant-numeric: tabular-nums;
  font-family: var(--font-code);
  text-align: right;
  font-weight: 650;
  font-size: 11px;
  color: var(--ink-2);
}

.wl-last.chg-up,
.wl-pct.chg-up {
  color: var(--mx-up);
}

.wl-last.chg-down,
.wl-pct.chg-down {
  color: var(--mx-down);
}

.wl-more {
  border: none;
  background: transparent;
  color: var(--faint);
  cursor: pointer;
  padding: 0;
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
  padding: 6px;
  flex-shrink: 0;
}

.wl-add-btn {
  width: 100%;
  border: 1px dashed var(--rule-strong);
  background: transparent;
  color: var(--accent);
  border-radius: 3px;
  padding: 5px;
  font-size: 11.5px;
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
  border-radius: 4px;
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

.is-stale .wl-last,
.is-stale .wl-pct {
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
</style>
