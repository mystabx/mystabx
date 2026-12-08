/** §10.1 sidebar IA — shell counts until catalog is wired. */

export type NavItemDef = {
  label: string;
  slug: string;
  count?: number;
  badge?: string;
  icon: string;
  /** Later / disabled shell (e.g. community). */
  later?: boolean;
};

export const homeNav: NavItemDef = { label: "首页", slug: "home", icon: "home" };

export const browseNav: NavItemDef[] = [
  { label: "柜台接入", slug: "brokers", count: 8, icon: "brokers" },
  { label: "行情", slug: "marketdata", count: 3, icon: "marketdata" },
  { label: "交易", slug: "trading", count: 2, icon: "trading" },
  { label: "风控", slug: "risk", count: 2, icon: "risk" },
  { label: "回测", slug: "backtest", count: 2, icon: "backtest" },
  { label: "搭建指南", slug: "guides", count: 4, icon: "guides" },
  { label: "代码示例", slug: "examples", count: 3, icon: "examples" },
  { label: "命令", slug: "commands", count: 4, icon: "commands" },
  { label: "配置", slug: "config", count: 2, icon: "config" },
  { label: "接口约定", slug: "api", count: 2, icon: "api" },
  { label: "专题", slug: "topics", count: 2, icon: "topics" },
];

export const learnNav: NavItemDef[] = [
  { label: "系统学习", slug: "learn", icon: "learn" },
  { label: "社区", slug: "community", icon: "community", later: true, badge: "规划中" },
  { label: "搭建手册", slug: "playbook", icon: "playbook", badge: "Ebook" },
];

/** All routable IA slugs (excludes later shells). */
export const iaRouteSlugs: string[] = [
  homeNav.slug,
  ...browseNav.map((n) => n.slug),
  ...learnNav.filter((n) => !n.later).map((n) => n.slug),
];

export const iaLabels: Record<string, string> = Object.fromEntries(
  [homeNav, ...browseNav, ...learnNav].map((n) => [n.slug, n.label]),
);
