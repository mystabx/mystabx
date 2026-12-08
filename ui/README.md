# ui

Vue 3 + Vite + TypeScript 浏览器界面。

首页为 **quant.land / quants.md 风格布局克隆**：顶栏、左侧 Browse、主栏（AI TRADER LIBRARY 像素标题、统计、Brokers 网格、Start here 标签+卡片、Playbook 横幅）、右侧 guides/papers、水印底纹。品牌文案为 **mystabx**。CTP 行情 WebSocket 保留为顶栏次要报价芯片（玉米主力，不打断主布局）。

```bash
cd ui && npm install && npm run dev
```

开发期由 Vite 代理 `/api` 与 `/ws` 到 `http://127.0.0.1:8080`；生产期构建产物将由 C++ 后端托管。

`./start.sh` 在缺少 `node_modules` 时会自动执行 `npm install`。行情合同见 [../docs/ctp-md-ws.md](../docs/ctp-md-ws.md)。
