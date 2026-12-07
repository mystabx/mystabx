<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { fetchResearchHealth } from '@/shared/api/research'

const health = ref<string>('checking…')

onMounted(async () => {
  try {
    const data = await fetchResearchHealth()
    health.value = `${data.service} · ${data.status}`
  } catch {
    health.value = 'research API offline (start when ready)'
  }
})
</script>

<template>
  <section class="panel">
    <h1>工作台</h1>
    <p>Vue 壳已就绪。只连接 Monitor / 研究 API，不直连 CTP。</p>
    <p class="muted" style="margin-top: 0.75rem">研究 API：{{ health }}</p>
  </section>
</template>
