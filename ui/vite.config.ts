import { defineConfig } from "vite";

// Scaffold placeholder: wire Vue plugin + /api|/ws proxy when implementing.
export default defineConfig({
  server: {
    proxy: {
      "/api": "http://127.0.0.1:8080",
      "/ws": {
        target: "ws://127.0.0.1:8080",
        ws: true,
      },
    },
  },
});
