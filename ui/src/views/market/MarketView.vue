<script setup lang="ts">
import { onMounted, shallowRef } from 'vue'
import { TickRingBuffer } from '@/features/market/tickBuffer'

const buffer = new TickRingBuffer(2048)
const lastCount = shallowRef(0)

onMounted(() => {
  buffer.push({ ts: Date.now(), last: 0, volume: 0 })
  lastCount.value = buffer.size
})
</script>

<template>
  <div class="card placeholder">
    <h2>行情缓冲</h2>
    <p class="muted">盘中热缓冲使用模块级环形队列 + shallowRef 抽样，禁止逐 Tick 深层 reactive。</p>
    <p class="muted">ring size: {{ lastCount }}</p>
  </div>
</template>

<style scoped>
.placeholder { padding: 24px; }
h2 { margin: 0 0 8px; color: var(--accent-strong); }
p { margin: 6px 0; }
</style>
