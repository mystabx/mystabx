# ui

Vue 3 + Vite + TypeScript 浏览器界面。

最小可运行本地栈：首页展示 API 健康状态 + **「CTP 行情推送」**卡片（EventSource → `/api/md/sse`，默认玉米主力）。

```bash
cd ui && npm install && npm run dev
```

开发期由 Vite 代理 `/api` 与 `/ws` 到 `http://127.0.0.1:8080`；生产期构建产物将由 C++ 后端托管。

`./start.sh` 在缺少 `node_modules` 时会自动执行 `npm install`。行情合同见 [../docs/ctp-md-sse.md](../docs/ctp-md-sse.md)。
