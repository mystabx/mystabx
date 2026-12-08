/// <reference types="vite/client" />

interface ImportMetaEnv {
  /** Dev-only Auth stub email (`.env.development.local`). */
  readonly VITE_LOCAL_TEST_EMAIL?: string;
  /** Dev-only Auth stub password (`.env.development.local`). */
  readonly VITE_LOCAL_TEST_PASSWORD?: string;
}

interface ImportMeta {
  readonly env: ImportMetaEnv;
}

declare module "*.vue" {
  import type { DefineComponent } from "vue";
  const component: DefineComponent<object, object, unknown>;
  export default component;
}
