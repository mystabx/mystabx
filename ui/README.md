# ui

Vue 3 + Vite + TypeScript 浏览器界面。

## `src/` 布局（v0.6.27）

```
src/
  App.vue                 # 壳入口
  main.ts
  styles/                 # tokens.css + index.css
  router/index.ts         # hash 路由，按侧栏 IA slug
  api/                    # health、membership stubs
  composables/            # useTheme / useEnvChip / useMembership / useAuth / useNoDragChrome / useBackdropDismiss
  components/
    layout/               # AppShell, SideBar, TopBar, SiteFooter
    nav/                  # SideNavIcon, NavItem, navConfig
    membership/           # MembershipModal
    auth/                 # AuthModal
    home/                 #（预留）
  views/
    portal/               # 门户：home + docs（目录/文章）
    backend/              # 后台：home/watchlist/markets/data + StubPage
  assets/brand/           # 预留；运行时字标仍用 public/
```

首页为 **quant.land / quants.md 风格布局克隆**。左侧 **§10.1 IA**（首页 / 浏览 / 学习）带 hover/active 与防误拖；游客侧栏底 **Upgrade & guide + 登录/注册**；登录后隐藏推广位，点侧栏用户卡打开 **UserMenu**（升级权益 → 会员弹层；主题子菜单；签到 / 退出；右上角关闭）。顶栏无用户芯片；**量化平台演示**：游客开登录，已登录进 `#/backend/home`（标签复用）；后台「行情」`#/backend/markets` 接 `/ws/md`（自选 / 主报价 / 盘口 / Tick，§12.6）。头像：英文首词首字母或中文末两字。PaidContentCard / Upgrade 英文标题用 **Inter**（`--font-sans`），中文 UI 用 **Hanken**（`--font-ui`）。

```bash
cd ui && npm install && npm run dev
```

可选：复制 `.env.development.example` → `.env.development.local`，填入 `VITE_LOCAL_TEST_EMAIL` / `VITE_LOCAL_TEST_PASSWORD`，开发态 Auth 登录框会预填（仅 `import.meta.env.DEV`；生产构建不读该文件）。

开发期由 Vite 代理 `/api` 与 `/ws` 到 `http://127.0.0.1:8080`。行情合同见 [../docs/marketdata/ctp-md-ws.md](../docs/marketdata/ctp-md-ws.md)。
