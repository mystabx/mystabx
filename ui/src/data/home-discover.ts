/** Homepage discover data — docs/product-design.md §11 */

export type BrokerEnv = "sim" | "live" | "exchange" | "reference";

export type BrokerCard = {
  id: string;
  name: string;
  meta: string;
  letter: string;
  color: string;
  light?: boolean;
  env: BrokerEnv;
  tags: string[];
  resourceCount: number;
  href: string;
};

export type StartTabId = "guides" | "brokers" | "commands" | "config" | "examples" | "api";

export type StartTab = {
  id: StartTabId;
  label: string;
  visibility: "on" | "soon" | "off";
  count: number;
};

export type CardSource = "site" | "official" | "community";
export type CardEnv = "read" | "paper" | "live";

export type StartCard = {
  id: string;
  tab: StartTabId;
  name: string;
  desc: string;
  source?: CardSource;
  env: CardEnv;
  recommended?: boolean;
  href: string;
};

function brokerMeta(count: number, tags: string[]): string {
  const head = count > 0 ? `${count} 篇相关` : "内容整理中";
  return `${head} · ${tags.join(" · ")}`;
}

const homeBrokersRaw: Omit<BrokerCard, "meta">[] = [
  {
    id: "hongyuan-sim",
    name: "宏源仿真",
    letter: "宏",
    color: "#2443b5",
    env: "sim",
    tags: ["仿真", "CTP"],
    resourceCount: 2,
    href: "#/brokers/hongyuan-sim",
  },
  {
    id: "simnow",
    name: "SimNow",
    letter: "SN",
    color: "#0e7c55",
    env: "sim",
    tags: ["仿真", "官方"],
    resourceCount: 1,
    href: "#/brokers/simnow",
  },
  {
    id: "hongyuan-live",
    name: "宏源实盘",
    letter: "实",
    color: "#c2413a",
    env: "live",
    tags: ["实盘", "CTP"],
    resourceCount: 1,
    href: "#/brokers/hongyuan-live",
  },
  {
    id: "mystabx-ref",
    name: "mystabx 参考实现",
    letter: "BX",
    color: "#15201b",
    env: "reference",
    tags: ["Vue3", "C++", "CTP"],
    resourceCount: 3,
    href: "#/brokers/mystabx-ref",
  },
  {
    id: "shfe",
    name: "上期所",
    letter: "SH",
    color: "#1a3a6b",
    env: "exchange",
    tags: ["交易所"],
    resourceCount: 0,
    href: "#/brokers/shfe",
  },
  {
    id: "dce",
    name: "大商所",
    letter: "DCE",
    color: "#9a5b06",
    light: true,
    env: "exchange",
    tags: ["交易所", "玉米"],
    resourceCount: 1,
    href: "#/brokers/dce",
  },
  {
    id: "czce",
    name: "郑商所",
    letter: "CZ",
    color: "#5e6b64",
    env: "exchange",
    tags: ["交易所"],
    resourceCount: 0,
    href: "#/brokers/czce",
  },
  {
    id: "cffex",
    name: "中金所",
    letter: "CF",
    color: "#2e5cff",
    env: "exchange",
    tags: ["交易所"],
    resourceCount: 0,
    href: "#/brokers/cffex",
  },
];

export const homeBrokers: BrokerCard[] = homeBrokersRaw.map((b) => ({
  ...b,
  meta: brokerMeta(b.resourceCount, b.tags),
}));

export const startTabs: StartTab[] = [
  { id: "guides", label: "搭建指南", visibility: "on", count: 1 },
  { id: "brokers", label: "柜台接入", visibility: "on", count: 1 },
  { id: "commands", label: "命令", visibility: "on", count: 1 },
  { id: "config", label: "配置", visibility: "on", count: 1 },
  { id: "examples", label: "代码示例", visibility: "on", count: 1 },
  { id: "api", label: "接口约定", visibility: "soon", count: 1 },
];

export const startCards: Record<StartTabId, StartCard[]> = {
  guides: [
    {
      id: "guide-ctp-md",
      tab: "guides",
      name: "接 CTP 行情",
      desc: "登录行情前置、订阅合约，经 md-feed 与 server_api 推到浏览器。",
      source: "site",
      env: "read",
      recommended: true,
      href: "#/guides/guide-ctp-md",
    },
    {
      id: "guide-start-local",
      tab: "guides",
      name: "本地启动参考实现",
      desc: "./start.sh 检查依赖，按 api → ui 拉起最小栈。",
      source: "site",
      env: "read",
      href: "#/guides/guide-start-local",
    },
    {
      id: "guide-ws-md",
      tab: "guides",
      name: "行情 WebSocket 接入",
      desc: "/ws/md 信封、断线重连、mock / CTP 来源与环境标识。",
      source: "site",
      env: "read",
      href: "#/guides/guide-ws-md",
    },
    {
      id: "guide-risk-checklist",
      tab: "guides",
      name: "风控检查清单",
      desc: "盘前 Guardian：限价带、手数、资金、时段与重复单。",
      source: "site",
      env: "read",
      href: "#/guides/guide-risk-checklist",
    },
    {
      id: "guide-sim-loop",
      tab: "guides",
      name: "仿真交易闭环",
      desc: "报单 → 风控 → 柜台回报 → 委托 / 成交 / 持仓核对。",
      source: "site",
      env: "paper",
      href: "#/guides/guide-sim-loop",
    },
    {
      id: "guide-backtest",
      tab: "guides",
      name: "回测步骤",
      desc: "历史数据、撮合假设、绩效解读（engine 目录骨架）。",
      source: "site",
      env: "read",
      href: "#/guides/guide-backtest",
    },
  ],
  brokers: [
    {
      id: "hongyuan-sim",
      tab: "brokers",
      name: "宏源仿真",
      desc: "优先对接；字段与凭证约定见 docs/brokers/ctp-hongyuan.md。",
      source: "official",
      env: "paper",
      recommended: true,
      href: "#/brokers/hongyuan-sim",
    },
    {
      id: "simnow",
      tab: "brokers",
      name: "SimNow",
      desc: "上期技术官方仿真环境接入笔记。",
      source: "official",
      env: "paper",
      href: "#/brokers/simnow",
    },
    {
      id: "hongyuan-live",
      tab: "brokers",
      name: "宏源实盘",
      desc: "实盘通道隔离与风险提示；仿真验证后再切换。",
      source: "official",
      env: "live",
      href: "#/brokers/hongyuan-live",
    },
    {
      id: "mystabx-ref",
      tab: "brokers",
      name: "mystabx 参考实现",
      desc: "Vue 3 + C++ server_api + CTP md-feed 本仓库栈。",
      source: "site",
      env: "read",
      href: "#/brokers/mystabx-ref",
    },
    {
      id: "dce",
      tab: "brokers",
      name: "大商所",
      desc: "品种 / 时段笔记；可关联玉米主力订阅示例。",
      source: "site",
      env: "read",
      href: "#/brokers/dce",
    },
  ],
  commands: [
    {
      id: "cmd-start",
      tab: "commands",
      name: "./start.sh",
      desc: "一键拉起 api(8080) → ui(5173)；端口占用时先 stop 再重启。",
      source: "site",
      env: "read",
      recommended: true,
      href: "#/commands/cmd-start",
    },
    {
      id: "cmd-stop",
      tab: "commands",
      name: "./start.sh stop",
      desc: "停止 .run/pids 跟踪的本栈进程。",
      source: "site",
      env: "read",
      href: "#/commands/cmd-stop",
    },
    {
      id: "cmd-check",
      tab: "commands",
      name: "./start.sh check",
      desc: "依赖与就绪检查，不拉起进程。",
      source: "site",
      env: "read",
      href: "#/commands/cmd-check",
    },
    {
      id: "cmd-build-api",
      tab: "commands",
      name: "构建 server_api",
      desc: "CMake / Drogon 构建提示与无二进制时 Python 桥回退。",
      source: "site",
      env: "read",
      href: "#/commands/cmd-build-api",
    },
  ],
  config: [
    {
      id: "cfg-hongyuan-sim",
      tab: "config",
      name: "宏源仿真 profile",
      desc: "deploy/config 模板与 env_mode=sim 约定。",
      source: "site",
      env: "paper",
      href: "#/config/cfg-hongyuan-sim",
    },
    {
      id: "cfg-live-isolation",
      tab: "config",
      name: "实盘隔离注意",
      desc: "仿真 / 实盘凭证与通道严格隔离，避免误连。",
      source: "site",
      env: "live",
      href: "#/config/cfg-live-isolation",
    },
    {
      id: "cfg-ports",
      tab: "config",
      name: "端口 8080 / 5173",
      desc: "本机默认 API 与 Vite 端口及占用处理。",
      source: "site",
      env: "read",
      href: "#/config/cfg-ports",
    },
    {
      id: "cfg-secrets",
      tab: "config",
      name: "凭证本地存放",
      desc: "密钥不入库；本地配置与 .gitignore 约定。",
      source: "site",
      env: "read",
      href: "#/config/cfg-secrets",
    },
  ],
  examples: [
    {
      id: "ex-ui-chip",
      tab: "examples",
      name: "Vue 行情芯片（历史）",
      desc: "顶栏环境芯片曾订阅 /ws/md；现已移除，逻辑见 composables。",
      source: "site",
      env: "read",
      href: "#/examples/ex-ui-chip",
    },
    {
      id: "ex-health",
      tab: "examples",
      name: "server_api 健康检查",
      desc: "GET /api/health 字段与 md 状态。",
      source: "site",
      env: "read",
      href: "#/examples/ex-health",
    },
    {
      id: "ex-md-feed",
      tab: "examples",
      name: "md-feed 管道",
      desc: "CTP 仅经 mystabx-md-feed；JSONL 管道到 server_api。",
      source: "site",
      env: "read",
      recommended: true,
      href: "#/examples/ex-md-feed",
    },
    {
      id: "ex-schemas",
      tab: "examples",
      name: "schemas 行情信封",
      desc: "hello / tick 信封与字段约定导读。",
      source: "site",
      env: "read",
      href: "#/examples/ex-schemas",
    },
  ],
  api: [],
};

export function sourceLabel(s?: CardSource): string {
  if (s === "official") return "官方";
  if (s === "community") return "社区";
  return "本站";
}

export function envLabel(e: CardEnv): string {
  if (e === "paper") return "仿真优先";
  if (e === "live") return "涉及实盘";
  return "只读";
}

export function envPillClass(e: CardEnv): string {
  if (e === "paper") return "pill-read";
  if (e === "live") return "pill-live";
  return "pill-read";
}
