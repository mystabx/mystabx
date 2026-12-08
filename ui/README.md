# ui

Vue 3 + Vite + TypeScript 浏览器界面。

首页为 **quant.land / quants.md 风格布局克隆**：浅色页底极淡浅蓝柔和渐变；顶栏始终 sticky 常显，离开页顶后半透明毛玻璃。顶栏（搜索、**环境芯片**、主题切换、GitHub `@mystabx` 浅色胶囊；无底部分隔线）、左侧 **§10.1 IA**（首页 / 浏览 Browse / 学习 Learn；**wordmark** 品牌；无右侧竖线）、主栏（左右分栏 hero：中文产品定位 + 单一字标视觉、参考栈特征格、Brokers、Start here、Playbook）、右侧 guides/papers、精简页脚（署名 + GitHub/License）、水印底纹。favicon / apple-touch 为字标裁切的 **BX + 红笔触**。Hero 为中文专业文案（知识库定位 +「国内期货市场（CTP）」参考栈说明 + 风险声明）；右侧仅单一字标。侧栏底部 **Upgrade & guide** 打开会员升级弹层（Lite/Pro/Pro+/Ultra、签到积分 stub）；其下为**用户信息占位**。CTP `/ws/md` 仍订阅玉米主力；环境芯片按 `hongyuan` 的 `env_mode` / `trading_env` 显示 **仿真** 或 **实盘**，**不**因 `source=ctp` 自动标实盘。

```bash
cd ui && npm install && npm run dev
```

开发期由 Vite 代理 `/api` 与 `/ws` 到 `http://127.0.0.1:8080`；生产期构建产物将由 C++ 后端托管。

`./start.sh` 在缺少 `node_modules` 时会自动执行 `npm install`。行情合同见 [../docs/ctp-md-ws.md](../docs/ctp-md-ws.md)。
