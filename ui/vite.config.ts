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
      // SSE: disable proxy response buffering so EventSource gets ticks promptly.
      "/api": {
        target: "http://127.0.0.1:8080",
        configure: (proxy) => {
          proxy.on("proxyReq", (_proxyReq, req) => {
            if (req.url && req.url.includes("/md/sse")) {
              // hint for intermediaries; Node http-proxy streams by default
            }
          });
        },
      },
      "/md": "http://127.0.0.1:8080",
      "/ws": {
        target: "ws://127.0.0.1:8080",
        ws: true,
      },
    },
  },
});
