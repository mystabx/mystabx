<script setup lang="ts">
import { onMounted, shallowRef } from 'vue'
import { TickRingBuffer } from '@/features/market/tickBuffer'

// R12: hot ticks stay outside deep reactive.
const buffer = new TickRingBuffer(2048)
const lastCount = shallowRef(0)

onMounted(() => {
  buffer.push({ ts: Date.now(), last: 0, volume: 0 })
  lastCount.value = buffer.size
})
</script>

<template>
  <section class="panel">
    <h1>行情</h1>
    <p>盘中热缓冲使用模块级环形队列 + shallowRef 抽样，禁止逐 Tick 深层 reactive。</p>
    <p class="muted" style="margin-top: 0.75rem">ring size: {{ lastCount }}</p>
  </section>
</template>
