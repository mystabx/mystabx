import path from "node:path";
import { fileURLToPath } from "node:url";
import { defineConfig } from "vite";
import vue from "@vitejs/plugin-vue";
import { mystabxDocsMiddleware } from "./vite-docs-middleware";

const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");

// Dev proxy matches docs/architecture.md §3.2 and start.sh defaults.
// /api/docs* is served from repo docs/ in Vite so the portal docs browser
// works even when the running server_api binary predates those routes.
export default defineConfig({
  plugins: [vue(), mystabxDocsMiddleware(repoRoot)],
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
