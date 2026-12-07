import { defineStore } from 'pinia'
import { ref, watch } from 'vue'
import type { ThemeMode } from '@/shared/types/admin'

const KEY = 'mystabx_theme'

function readInitial(): ThemeMode {
  const saved = localStorage.getItem(KEY)
  if (saved === 'light' || saved === 'dark') return saved
  return 'dark'
}

export const useThemeStore = defineStore('theme', () => {
  const theme = ref<ThemeMode>(readInitial())

  function apply(mode: ThemeMode) {
    document.documentElement.setAttribute('data-theme', mode)
  }

  function setTheme(mode: ThemeMode) {
    theme.value = mode
  }

  function toggle() {
    theme.value = theme.value === 'dark' ? 'light' : 'dark'
  }

  apply(theme.value)
  watch(theme, (v) => {
    localStorage.setItem(KEY, v)
    apply(v)
  })

  return { theme, setTheme, toggle }
})
