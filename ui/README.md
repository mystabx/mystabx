# ui

Vue 3 + Vite + TypeScript 浏览器界面。

最小可运行本地栈：`index.html`、`src/App.vue`（拉取 `/api/health`）、Vite 开发代理。

```bash
cd ui && npm install && npm run dev
```

开发期由 Vite 代理 `/api` 与 `/ws` 到 `http://127.0.0.1:8080`；生产期构建产物将由 C++ 后端托管。

`./start.sh` 在缺少 `node_modules` 时会自动执行 `npm install`。
