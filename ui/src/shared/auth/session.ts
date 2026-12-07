import { defineStore } from 'pinia'

/** Low-frequency UI auth state only — never store tick streams here. */
export const useSessionStore = defineStore('session', {
  state: () => ({
    actor: 'local-dev',
    roles: ['researcher'] as string[],
  }),
})
