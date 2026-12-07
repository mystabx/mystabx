import { defineStore } from 'pinia'
import { computed, ref } from 'vue'
import type { AuthUser } from '@/shared/types/admin'
import { DEMO_PASSWORD, users } from '@/mocks/seed'

const KEY = 'mystabx_session'

function loadSession(): AuthUser | null {
  try {
    const raw = localStorage.getItem(KEY)
    return raw ? (JSON.parse(raw) as AuthUser) : null
  } catch {
    return null
  }
}

export const useAuthStore = defineStore('auth', () => {
  const user = ref<AuthUser | null>(loadSession())
  const error = ref('')
  const isAuthenticated = computed(() => !!user.value)

  function login(username: string, password: string, remember = true) {
    error.value = ''
    const found = users.find((u) => u.username === username && u.status === 'active')
    if (!found || password !== DEMO_PASSWORD) {
      error.value = '用户名或密码错误（演示密码：mystabx）'
      return false
    }
    const session: AuthUser = {
      id: found.id,
      username: found.username,
      displayName: found.displayName,
      roleIds: [...found.roleIds],
      mode: found.mode,
    }
    user.value = session
    if (remember) localStorage.setItem(KEY, JSON.stringify(session))
    else localStorage.removeItem(KEY)
    return true
  }

  function logout() {
    user.value = null
    localStorage.removeItem(KEY)
  }

  return { user, error, isAuthenticated, login, logout }
})
