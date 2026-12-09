import path from "node:path";
import { fileURLToPath } from "node:url";
import { defineConfig } from "vite";
import vue from "@vitejs/plugin-vue";
import { mystabxDocsMiddleware } from "./vite-docs-middleware";
import { mystabxMdHistoryMiddleware } from "./vite-md-history-middleware";
import { mystabxSettingsMiddleware } from "./vite-settings-middleware";

const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");

// Dev proxy matches docs/architecture.md §3.2 and start.sh defaults.
// /api/docs* is served from repo docs/ in Vite so the portal docs browser
// works even when the running server_api binary predates those routes.
// /api/md/history via Python md.history_cli (Parquet + SQLite/CSV) until C++ exposes it.
// /api/settings/* via api/settings_catalog.py so the page works before server_api is rebuilt.
export default defineConfig({
  plugins: [
    vue(),
    mystabxDocsMiddleware(repoRoot),
    mystabxMdHistoryMiddleware(repoRoot),
    mystabxSettingsMiddleware(repoRoot),
  ],
  build: {
    rollupOptions: {
      output: {
        // Keep heavy chart vendor off the portal/docs first paint (§14.9).
        manualChunks(id) {
          if (id.includes("node_modules/lightweight-charts")) {
            return "vendor-lwc";
          }
          if (id.includes("node_modules/vue") || id.includes("node_modules/vue-router")) {
            return "vendor-vue";
          }
          if (id.includes("node_modules/marked")) {
            return "vendor-marked";
          }
        },
      },
    },
  },
  server: {
    host: "127.0.0.1",
    port: 5173,
    strictPort: true,
    proxy: {
      "/api": "http://127.0.0.1:8080",
      "/md": "http://127.0.0.1:8080",
      "/ws": {
        target: "ws://127.0.0.1:8080",
        ws: true,
      },
    },
  },
});
