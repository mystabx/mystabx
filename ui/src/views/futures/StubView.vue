<script setup lang="ts">
import { computed } from 'vue'
import { useRoute } from 'vue-router'

const route = useRoute()
const title = computed(() => (route.meta.title as string) || '功能占位')
const subtitle = computed(() => (route.meta.subtitle as string) || '期货模块占位页，后续对接 Monitor / Studio API')
</script>

<template>
  <div class="stub card">
    <h2>{{ title }}</h2>
    <p class="muted">{{ subtitle }}</p>
    <p class="hint">路由 <code class="mono">{{ route.path }}</code> 已接入侧栏；当前为前端 stub，不含 CTP 直连。</p>
  </div>
</template>

<style scoped>
.stub { padding: 20px; display: grid; gap: 8px; }
.stub h2 { margin: 0; font-size: 18px; color: var(--text-1); }
.hint { margin: 8px 0 0; color: var(--text-2); font-size: 13px; line-height: 1.6; }
</style>
