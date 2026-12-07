<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { fetchStability, setStability, type StabilitySession } from '@/shared/api/admin'

const session = ref<StabilitySession | null>(null)
const error = ref('')
const busy = ref(false)

async function load() {
  try {
    session.value = await fetchStability()
    error.value = ''
  } catch {
    error.value = '读取压测状态失败，请确认 Studio API 已启动'
  }
}

onMounted(() => {
  void load()
})

async function act(action: 'start' | 'stop') {
  busy.value = true
  error.value = ''
  try {
    session.value = await setStability(action)
  } catch {
    error.value = '更新压测状态失败'
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <section class="card panel">
    <p class="muted">期货压测必须手动开始。停止后进入休市统计，只累计计数，不向柜台发单，也不直连 CTP。</p>
    <div class="row" v-if="session">
      <span class="tag" :class="session.running ? 'tag-red' : 'tag-gray'">
        {{ session.running ? '运行中' : session.phase === 'off_hours_stats' ? '休市统计' : '未开始' }}
      </span>
      <span class="muted">采样 {{ session.sampled }}</span>
    </div>
    <p v-if="session" class="note">{{ session.note }}</p>
    <div class="actions">
      <button class="btn btn-primary btn-sm" type="button" :disabled="busy || session?.running" @click="act('start')">
        开始压测
      </button>
      <button class="btn btn-ghost btn-sm" type="button" :disabled="busy || !session?.running" @click="act('stop')">
        停止并只统计
      </button>
      <span v-if="error" class="err">{{ error }}</span>
    </div>
  </section>
</template>

<style scoped>
.panel { padding: 16px; display: grid; gap: 12px; }
.row { display: flex; align-items: center; gap: 10px; }
.note { margin: 0; color: var(--text-2); line-height: 1.6; }
.actions { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
.err { color: var(--danger); font-size: 12px; }
</style>
