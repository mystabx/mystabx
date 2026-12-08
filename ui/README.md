# ui

Vue 3 + Vite + TypeScript 浏览器界面。

首页为 **quant.land / quants.md 风格布局克隆**：顶栏（搜索、**环境芯片**、主题切换、GitHub `@mystabx` 浅色胶囊）、左侧 Browse（**wordmark** 品牌）、主栏（**MYSTABX LIBRARY** 像素标题 + 品牌图标、统计、Brokers、Start here、Playbook）、右侧 guides/papers、精简页脚（署名 + GitHub/License）、水印底纹。侧栏底部深色胶囊为**用户信息占位**（头像 + Display name，待登录接入）。CTP `/ws/md` 仍订阅玉米主力；环境芯片按 `md.mode`/`source` 显示 **实盘**（ctp）或 **SIM**（mock），并与 `/api/health.env` 对齐。

```bash
cd ui && npm install && npm run dev
```

开发期由 Vite 代理 `/api` 与 `/ws` 到 `http://127.0.0.1:8080`；生产期构建产物将由 C++ 后端托管。

`./start.sh` 在缺少 `node_modules` 时会自动执行 `npm install`。行情合同见 [../docs/ctp-md-ws.md](../docs/ctp-md-ws.md)。
