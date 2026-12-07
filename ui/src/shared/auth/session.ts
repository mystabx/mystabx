import { defineStore } from 'pinia'
import { useAuthStore } from '@/stores/auth'

/** Low-frequency UI auth state only — never store tick streams here. */
export const useSessionStore = defineStore('session', {
  getters: {
    actor: () => useAuthStore().user?.username ?? 'anonymous',
    roles: () => useAuthStore().user?.roleIds ?? [],
  },
})
