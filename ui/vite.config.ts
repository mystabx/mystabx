import { defineConfig } from "vite";
import vue from "@vitejs/plugin-vue";

// Dev proxy matches docs/architecture.md §3.2 and start.sh defaults.
export default defineConfig({
  plugins: [vue()],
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
