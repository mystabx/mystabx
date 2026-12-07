<script setup lang="ts">
import { computed, ref, watch as vueWatch } from 'vue'
import { watchRows } from '@/mocks/seed'
import type { WatchRow } from '@/shared/types/admin'
import PaginationBar from '@/components/common/PaginationBar.vue'
import { usePagination } from '@/shared/usePagination'

const q = ref('')
const filter = ref<'全部' | '观察' | '持仓' | '回测' | '仿真'>('全部')
const selectedId = ref(watchRows[0]?.id || '')

const counts = computed(() => ({
  全部: watchRows.length,
  观察: watchRows.filter((r) => r.status === '观察').length,
  持仓: watchRows.filter((r) => r.status === '持仓').length,
  回测: watchRows.filter((r) => r.status === '回测').length,
  仿真: watchRows.filter((r) => r.status === '仿真').length,
}))

const filtered = computed(() =>
  watchRows.filter((r) => {
    if (filter.value !== '全部' && r.status !== filter.value) return false
    const s = q.value.trim().toLowerCase()
    if (!s) return true
    return r.symbol.toLowerCase().includes(s) || r.name.includes(s) || r.exchange.toLowerCase().includes(s)
  }),
)
const { page, pageSize, pageCount, total, paged, setPage, setPageSize } = usePagination(filtered, 30)
vueWatch([q, filter], () => setPage(1))

const selected = computed(() => filtered.value.find((r) => r.id === selectedId.value) || filtered.value[0] || null)

function select(row: WatchRow) {
  selectedId.value = row.id
}

function pctClass(v: number) {
  return v > 0 ? 'up' : v < 0 ? 'down' : ''
}

function statusTag(s: WatchRow['status']) {
  if (s === '观察') return 'tag-accent'
  if (s === '持仓') return 'tag-purple'
  if (s === '回测') return 'tag-blue'
  return 'tag-green'
}

const rules = computed(() => {
  const r = selected.value
  if (!r) return []
  return [
    { ok: r.bias > 0, text: `偏度阈值 > 0（当前 ${r.bias.toFixed(2)}）` },
    { ok: Math.abs(r.changePct) < 2, text: '日内波动未触发熔断' },
    { ok: r.volume > 30000, text: '成交量充足' },
    { ok: r.openInterest > 50000, text: '持仓量健康' },
    { ok: r.rulesPass >= 3, text: '规则通过数 ≥ 3' },
    { ok: r.status !== '回测' || r.rulesPass >= 3, text: '回测标签与规则一致' },
  ]
})
</script>

<template>
  <div class="watch" v-if="selected">
    <div class="left">
      <div class="toolbar">
        <div class="chip-row">
          <button
            v-for="k in (['全部','观察','持仓','回测','仿真'] as const)"
            :key="k"
            class="chip"
            :class="{ active: filter === k }"
            type="button"
            @click="filter = k"
          >{{ k }} {{ counts[k] }}</button>
        </div>
        <div class="search-box">
          <span class="icon">⌕</span>
          <input class="input" v-model="q" placeholder="搜索合约 / 品种 / 交易所" />
        </div>
      </div>

      <div class="card table-wrap">
        <table class="data-table">
          <thead>
            <tr>
              <th>合约</th>
              <th>交易所</th>
              <th class="num">最新</th>
              <th class="num">涨跌%</th>
              <th class="num">偏度</th>
              <th class="num">成交量</th>
              <th class="num">持仓</th>
              <th>状态</th>
              <th class="num">规则</th>
            </tr>
          </thead>
          <tbody>
            <tr
              v-for="row in paged"
              :key="row.id"
              :class="{ active: selected?.id === row.id }"
              @click="select(row)"
            >
              <td>
                <div class="sym">{{ row.symbol }}</div>
                <div class="muted name">{{ row.name }}</div>
              </td>
              <td>{{ row.exchange }}</td>
              <td class="num mono">{{ row.last.toLocaleString() }}</td>
              <td class="num mono" :class="pctClass(row.changePct)">{{ row.changePct > 0 ? '+' : '' }}{{ row.changePct.toFixed(2) }}%</td>
              <td class="num mono" :class="pctClass(row.bias)">{{ row.bias.toFixed(2) }}</td>
              <td class="num mono">{{ row.volume.toLocaleString() }}</td>
              <td class="num mono">{{ row.openInterest.toLocaleString() }}</td>
              <td><span class="tag" :class="statusTag(row.status)">{{ row.status }}</span></td>
              <td class="num">{{ row.rulesPass }}/{{ row.rulesTotal }}</td>
            </tr>
          </tbody>
        </table>
        <div v-if="!filtered.length" class="empty">无匹配合约</div>
      </div>
      <PaginationBar
        :page="page"
        :page-size="pageSize"
        :total="total"
        :page-count="pageCount"
        @update:page="setPage"
        @update:page-size="setPageSize"
      />
    </div>

    <aside class="detail card">
      <div class="d-head">
        <div>
          <div class="d-name">{{ selected.name }}</div>
          <div class="muted">{{ selected.symbol }} · {{ selected.exchange }}</div>
        </div>
        <div class="d-price mono" :class="pctClass(selected.changePct)">
          {{ selected.last.toLocaleString() }}
          <span class="pct">{{ selected.changePct > 0 ? '+' : '' }}{{ selected.changePct.toFixed(2) }}%</span>
        </div>
      </div>

      <div class="chart" aria-hidden="true">
        <svg viewBox="0 0 280 120" width="100%" height="120">
          <polyline
            fill="none"
            :stroke="selected.changePct >= 0 ? 'var(--up)' : 'var(--down)'"
            stroke-width="2"
            :points="selected.spark.map((v,i)=>`${20+i*26},${110-v*14}`).join(' ')"
          />
          <line x1="16" y1="110" x2="268" y2="110" stroke="var(--accent-line)" />
        </svg>
      </div>

      <div class="panel-title">规则校验</div>
      <ul class="rules">
        <li v-for="(rule, idx) in rules" :key="idx">
          <span :class="rule.ok ? 'ok' : 'bad'">{{ rule.ok ? '✓' : '✕' }}</span>
          <span>{{ rule.text }}</span>
        </li>
      </ul>

      <div class="intel">
        <div class="panel-title">研究摘要</div>
        <p>
          {{ selected.name }} 当前偏度 {{ selected.bias.toFixed(2) }}，
          状态「{{ selected.status }}」。演示数据仅用于界面，后续由 Monitor 快照与 studio 实验报告填充。
        </p>
      </div>
    </aside>
  </div>
</template>

<style scoped>
.watch { display: grid; grid-template-columns: 1fr 320px; gap: 12px; min-height: 100%; }
.left { min-width: 0; display: flex; flex-direction: column; gap: 10px; }
.table-wrap { overflow: auto; }
.sym { color: var(--text-1); font-weight: 600; }
.name { font-size: 11px; }
.detail { padding: 14px; display: flex; flex-direction: column; gap: 12px; min-height: 0; }
.d-head { display: flex; justify-content: space-between; gap: 10px; }
.d-name { font-size: 18px; font-weight: 650; }
.d-price { font-size: 22px; font-weight: 700; text-align: right; }
.d-price .pct { display: block; font-size: 12px; font-weight: 500; }
.chart {
  border: 1px solid var(--accent-line); border-radius: var(--radius-md);
  background: var(--bg-3); padding: 6px;
}
.rules { list-style: none; margin: 0; padding: 0; display: grid; gap: 8px; }
.rules li { display: flex; gap: 8px; color: var(--text-2); font-size: 12px; }
.rules .ok { color: var(--ok); }
.rules .bad { color: var(--up); }
.intel {
  margin-top: auto; padding: 10px; border-radius: var(--radius-md);
  background: var(--accent-soft); border: 1px solid var(--accent-line);
}
.intel p { margin: 6px 0 0; color: var(--text-2); font-size: 12px; line-height: 1.55; }
@media (max-width: 1100px) {
  .watch { grid-template-columns: 1fr; }
}
</style>
