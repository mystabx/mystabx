/** Portal §10.1 IA (docs-folder driven) + backend §12 fixed sidebar (not docs-driven). */

export type NavItemDef = {
  label: string;
  slug: string;
  /** Optional fallback until /api/docs loads (portal only). */
  count?: number;
  badge?: string;
  icon: string;
  /** Later / disabled shell (e.g. community). */
  later?: boolean;
  /** Route name override (defaults to slug). */
  routeName?: string;
  /** Hash path without `#` (e.g. `/backend/markets`). Defaults to `/{slug}`. */
  path?: string;
  /** Nested backend items (e.g. 设置 → 环境管理 / 数据配置). */
  children?: NavItemDef[];
  /**
   * Portal docs: sidebar click opens this article stem first (still under `docs/<slug>/`).
   * Catalog remains at `/{slug}`; breadcrumb can return there.
   */
  defaultDoc?: string;
};

export type NavGroupDef = {
  heading: string;
  items: NavItemDef[];
};

export const homeNav: NavItemDef = { label: "首页", slug: "home", icon: "home", path: "/home" };

export const browseNav: NavItemDef[] = [
  { label: "柜台接入", slug: "brokers", icon: "brokers", path: "/brokers" },
  { label: "行情", slug: "marketdata", icon: "marketdata", path: "/marketdata" },
  { label: "交易", slug: "trading", icon: "trading", path: "/trading" },
  { label: "风控", slug: "risk", icon: "risk", path: "/risk" },
  { label: "回测", slug: "backtest", icon: "backtest", path: "/backtest" },
  { label: "搭建指南", slug: "guides", icon: "guides", path: "/guides" },
  { label: "代码示例", slug: "examples", icon: "examples", path: "/examples" },
  { label: "命令", slug: "commands", icon: "commands", path: "/commands" },
  { label: "配置", slug: "config", icon: "config", path: "/config" },
  { label: "接口约定", slug: "api", icon: "api", path: "/api" },
  { label: "专题", slug: "topics", icon: "topics", path: "/topics" },
];

export const learnNav: NavItemDef[] = [
  {
    label: "系统学习",
    slug: "learn",
    icon: "learn",
    path: "/learn/operations-manual",
    /** 操作手册；≠ 搭建手册 playbook */
    defaultDoc: "operations-manual",
  },
  { label: "社区", slug: "community", icon: "community", later: true, badge: "规划中", path: "/community" },
  {
    label: "搭建手册",
    slug: "playbook",
    icon: "playbook",
    badge: "Ebook",
    path: "/playbook/architecture",
    /** 架构文档；≠ 系统学习操作手册 */
    defaultDoc: "architecture",
  },
];

/** 量化平台演示（后台）侧栏首页 — 固定菜单，不读 docs/。 */
export const backendHomeNav: NavItemDef = {
  label: "工作台",
  slug: "backend-home",
  icon: "home",
  routeName: "backend-home",
  path: "/backend/home",
};

/**
 * 后台固定侧栏（product-design §12）。
 * Fincept 终端模块风格：交易 / 研究 / 系统；行情已换真页（§12.6），其余 stub 可后续换。
 */
export const backendNavGroups: NavGroupDef[] = [
  {
    heading: "交易 Trading",
    items: [
      {
        label: "自选",
        slug: "backend-watchlist",
        icon: "star",
        routeName: "backend-watchlist",
        path: "/backend/watchlist",
      },
      {
        label: "行情",
        slug: "backend-markets",
        icon: "marketdata",
        routeName: "backend-markets",
        path: "/backend/markets",
      },
      {
        label: "交易台",
        slug: "backend-trading",
        icon: "trading",
        routeName: "backend-trading",
        path: "/backend/trading",
      },
      {
        label: "组合",
        slug: "backend-portfolio",
        icon: "topics",
        routeName: "backend-portfolio",
        path: "/backend/portfolio",
      },
    ],
  },
  {
    heading: "研究 Research",
    items: [
      {
        label: "资讯",
        slug: "backend-news",
        icon: "guides",
        routeName: "backend-news",
        path: "/backend/news",
      },
      {
        label: "回测",
        slug: "backend-backtest",
        icon: "backtest",
        routeName: "backend-backtest",
        path: "/backend/backtest",
      },
      {
        label: "策略",
        slug: "backend-algo",
        icon: "examples",
        routeName: "backend-algo",
        path: "/backend/algo",
      },
      {
        label: "分析",
        slug: "backend-analytics",
        icon: "risk",
        routeName: "backend-analytics",
        path: "/backend/analytics",
      },
    ],
  },
  {
    heading: "系统 System",
    items: [
      {
        label: "设置",
        slug: "backend-settings",
        icon: "config",
        routeName: "backend-settings",
        path: "/backend/settings",
        children: [
          {
            label: "环境管理",
            slug: "backend-settings-environments",
            icon: "brokers",
            routeName: "backend-settings-environments",
            path: "/backend/settings/environments",
          },
          {
            label: "数据配置",
            slug: "backend-settings-data",
            icon: "marketdata",
            routeName: "backend-settings-data",
            path: "/backend/settings/data-sources",
          },
        ],
      },
      {
        label: "个人资料",
        slug: "backend-profile",
        icon: "community",
        routeName: "backend-profile",
        path: "/backend/profile",
      },
    ],
  },
];

/** Flat list for router registration (order = group order). */
export const backendNav: NavItemDef[] = backendNavGroups.flatMap((g) => g.items);

/** Portal routable IA slugs (excludes later shells). */
export const iaRouteSlugs: string[] = [
  homeNav.slug,
  ...browseNav.map((n) => n.slug),
  ...learnNav.filter((n) => !n.later).map((n) => n.slug),
];

/** Portal doc browser slugs (= docs/<subdir>). Backend never uses these. */
export const docsSlugs: string[] = [
  ...browseNav.map((n) => n.slug),
  ...learnNav.filter((n) => !n.later).map((n) => n.slug),
];

function withChildren(items: NavItemDef[]): NavItemDef[] {
  return items.flatMap((item) => [item, ...(item.children ?? [])]);
}

export const iaLabels: Record<string, string> = Object.fromEntries(
  withChildren([homeNav, ...browseNav, ...learnNav, backendHomeNav, ...backendNav]).map((n) => [
    n.slug,
    n.label,
  ]),
);
