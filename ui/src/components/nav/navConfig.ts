/** Portal §10.1 IA + backend demo sidebar. Counts come from GET /api/docs. */

export type NavItemDef = {
  label: string;
  slug: string;
  /** Optional fallback until /api/docs loads. */
  count?: number;
  badge?: string;
  icon: string;
  /** Later / disabled shell (e.g. community). */
  later?: boolean;
  /** Route name override (defaults to slug). */
  routeName?: string;
};

export const homeNav: NavItemDef = { label: "首页", slug: "home", icon: "home" };

export const browseNav: NavItemDef[] = [
  { label: "柜台接入", slug: "brokers", icon: "brokers" },
  { label: "行情", slug: "marketdata", icon: "marketdata" },
  { label: "交易", slug: "trading", icon: "trading" },
  { label: "风控", slug: "risk", icon: "risk" },
  { label: "回测", slug: "backtest", icon: "backtest" },
  { label: "搭建指南", slug: "guides", icon: "guides" },
  { label: "代码示例", slug: "examples", icon: "examples" },
  { label: "命令", slug: "commands", icon: "commands" },
  { label: "配置", slug: "config", icon: "config" },
  { label: "接口约定", slug: "api", icon: "api" },
  { label: "专题", slug: "topics", icon: "topics" },
];

export const learnNav: NavItemDef[] = [
  { label: "系统学习", slug: "learn", icon: "learn" },
  { label: "社区", slug: "community", icon: "community", later: true, badge: "规划中" },
  { label: "搭建手册", slug: "playbook", icon: "playbook", badge: "Ebook" },
];

/** 量化平台演示（后台）侧栏 — 同壳层，菜单不同。 */
export const backendHomeNav: NavItemDef = {
  label: "工作台",
  slug: "backend-home",
  icon: "home",
  routeName: "backend-home",
};

export const backendNav: NavItemDef[] = [
  { label: "行情", slug: "backend-markets", icon: "marketdata", routeName: "backend-markets" },
  { label: "交易台", slug: "backend-trading", icon: "trading", routeName: "backend-trading" },
  { label: "组合", slug: "backend-portfolio", icon: "topics", routeName: "backend-portfolio" },
  { label: "资讯", slug: "backend-news", icon: "guides", routeName: "backend-news" },
  { label: "回测", slug: "backend-backtest", icon: "backtest", routeName: "backend-backtest" },
  { label: "策略", slug: "backend-algo", icon: "examples", routeName: "backend-algo" },
  { label: "分析", slug: "backend-analytics", icon: "risk", routeName: "backend-analytics" },
  { label: "设置", slug: "backend-settings", icon: "config", routeName: "backend-settings" },
  { label: "个人资料", slug: "backend-profile", icon: "community", routeName: "backend-profile" },
];

/** Portal routable IA slugs (excludes later shells). */
export const iaRouteSlugs: string[] = [
  homeNav.slug,
  ...browseNav.map((n) => n.slug),
  ...learnNav.filter((n) => !n.later).map((n) => n.slug),
];

/** Portal doc browser slugs (= docs/<subdir>). */
export const docsSlugs: string[] = [
  ...browseNav.map((n) => n.slug),
  ...learnNav.filter((n) => !n.later).map((n) => n.slug),
];

export const iaLabels: Record<string, string> = Object.fromEntries(
  [homeNav, ...browseNav, ...learnNav, backendHomeNav, ...backendNav].map((n) => [
    n.slug,
    n.label,
  ]),
);
