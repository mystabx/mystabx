<script setup lang="ts">
import { useThemeStore } from '@/stores/theme'
const theme = useThemeStore()
</script>

<template>
  <button class="btn btn-ghost btn-sm theme-toggle" type="button" @click="theme.toggle()" :title="theme.theme === 'dark' ? '切换浅色主题' : '切换深色主题'">
    <span v-if="theme.theme === 'dark'">浅色</span>
    <span v-else>深色</span>
  </button>
</template>
