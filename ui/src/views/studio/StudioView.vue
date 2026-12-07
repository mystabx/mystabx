<script setup lang="ts">
import { onMounted, ref } from 'vue'
import FactorGridStub from '@/features/grid/FactorGridStub.vue'
import { fetchStudioHealth } from '@/shared/api/studio'

const health = ref('checking…')
onMounted(async () => {
  try {
    const data = await fetchStudioHealth()
    health.value = `${data.service ?? 'studio'} · ${data.status}`
  } catch {
    health.value = 'studio API offline（mock 页面仍可用）'
  }
})
</script>

<template>
  <div class="stack">
    <div class="card placeholder">
      <h2>研究工作室</h2>
      <p class="muted">因子声明、实验编排与报告入口。后续对接 studio.factor / studio.experiment。</p>
      <p class="muted">Studio API：{{ health }}</p>
    </div>
    <div class="card grid-wrap">
      <div class="panel-title">因子宽表占位（系统列表已接 vxe-table；宽表列稍后接入）</div>
      <FactorGridStub />
    </div>
  </div>
</template>

<style scoped>
.stack { display: flex; flex-direction: column; gap: 12px; }
.placeholder, .grid-wrap { padding: 18px; }
h2 { margin: 0 0 8px; color: var(--accent-strong); }
p { margin: 6px 0; }
.panel-title { margin-bottom: 10px; }
</style>
