<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { fetchCompliance, type ComplianceSnapshot } from '@/shared/api/admin'

const traceId = ref('')
const error = ref('')
const loading = ref(false)
const snap = ref<ComplianceSnapshot | null>(null)

async function load(trace = '') {
  loading.value = true
  error.value = ''
  try {
    snap.value = await fetchCompliance(trace)
  } catch {
    error.value = '读取合规快照失败，请确认 Studio API 已启动'
    snap.value = null
  } finally {
    loading.value = false
  }
}

onMounted(() => {
  void load()
})

function onSubmit() {
  void load(traceId.value)
}
</script>

<template>
  <div class="stack">
    <section class="card panel" v-if="snap">
      <div class="stats">
        <div><span class="k">通道</span><strong>{{ snap.channel }}</strong></div>
        <div><span class="k">CTP 直连</span><strong>{{ snap.ctp_direct ? '是' : '否' }}</strong></div>
        <div><span class="k">柜台已连接</span><strong>{{ snap.connected ? '是' : '否' }}</strong></div>
        <div><span class="k">报单</span><strong class="mono">{{ snap.order_count }}</strong></div>
        <div><span class="k">撤单</span><strong class="mono">{{ snap.cancel_count }}</strong></div>
      </div>
      <div>
        <div class="k">当前不支持</div>
        <ul>
          <li v-for="item in snap.unsupported" :key="item">{{ item }}</li>
        </ul>
      </div>
    </section>

    <form class="toolbar" @submit.prevent="onSubmit">
      <div class="search-box">
        <span class="icon">⌕</span>
        <input class="input" v-model="traceId" placeholder="按 trace_id / 合约 / actor 取证" />
      </div>
      <button class="btn btn-primary btn-sm" type="submit" :disabled="loading">查询</button>
      <span v-if="error" class="err">{{ error }}</span>
    </form>

    <div class="card table-wrap" v-if="snap">
      <table class="data-table">
        <thead>
          <tr>
            <th>时间</th><th>trace_id</th><th>Actor</th><th>Action</th><th>Target</th><th>结果</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="row in snap.events" :key="row.trace_id + row.time">
            <td class="mono">{{ row.time }}</td>
            <td class="mono">{{ row.trace_id }}</td>
            <td>{{ row.actor }}</td>
            <td class="mono">{{ row.action }}</td>
            <td class="mono">{{ row.target }}</td>
            <td>{{ row.result }}</td>
          </tr>
        </tbody>
      </table>
      <div v-if="traceId.trim() && !snap.events.length" class="empty">无匹配事件</div>
      <div v-else-if="!traceId.trim()" class="empty">输入 trace_id 后查询事件链</div>
    </div>
  </div>
</template>

<style scoped>
.stack { display: flex; flex-direction: column; gap: 12px; min-height: 100%; }
.panel { padding: 16px; display: grid; gap: 12px; }
.stats { display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 10px; }
.k { display: block; color: var(--text-3); font-size: 12px; margin-bottom: 4px; }
ul { margin: 0; padding-left: 18px; color: var(--text-2); display: grid; gap: 4px; }
.table-wrap { overflow: auto; flex: 1; }
.err { color: var(--danger); font-size: 12px; }
@media (max-width: 960px) {
  .stats { grid-template-columns: 1fr 1fr; }
}
</style>
