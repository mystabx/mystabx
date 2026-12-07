/// <reference types="vite/client" />

import 'vue-router'

declare module 'vue-router' {
  interface RouteMeta {
    title?: string
    subtitle?: string
    public?: boolean
    hideHead?: boolean
  }
}

declare module '*.vue' {
  import type { DefineComponent } from 'vue'
  const component: DefineComponent<object, object, unknown>
  export default component
}

interface ImportMetaEnv {
  readonly VITE_STUDIO_API_BASE?: string
}

interface ImportMeta {
  readonly env: ImportMetaEnv
}
