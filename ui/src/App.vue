<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from "vue";

type Health = {
  ok?: boolean;
  service?: string;
  impl?: string;
  version?: string;
  env?: string;
  error?: string;
  md?: {
    mode?: string;
    note?: string;
    corn_main?: string;
    env_mode?: string;
    trading_env?: string;
  };
};

type Tick = {
  inst?: string;
  last?: number | null;
  bid1?: number | null;
  ask1?: number | null;
  vol?: number | null;
  ts?: string;
  source?: string;
  seq?: number;
};

type WsEnvelope = {
  type?: string;
  env?: string;
  seq?: number;
  data?: Tick & {
    ok?: boolean;
    mode?: string;
    note?: string;
    corn_main?: string;
    inst?: string | string[];
  };
};

type NavItem = { label: string; count?: number; badge?: string; current?: boolean; icon: string };
type Broker = { name: string; meta: string; letter: string; color: string; light?: boolean };
type ResourceCard = {
  name: string;
  desc: string;
  official?: boolean;
  trades: "read" | "live" | "paper";
  stars: string;
};
type Guide = { title: string; source: string };
type Paper = { title: string; id: string };
/** Sidebar bottom user chip — stub until auth lands. */
type CurrentUser = {
  id: string | null;
  displayName: string;
  avatarUrl: string | null;
};

const THEME_KEY = "mystabx-theme";

const health = ref<Health | null>(null);
const cornInst = ref("c2705");
const tick = ref<Tick | null>(null);
const wsState = ref<"connecting" | "live" | "error">("connecting");
const wsDetail = ref("连接中…");
const mdMode = ref("");
/** Trading env from health/WS (hongyuan env_mode); never infer live from source=ctp. */
const feedEnv = ref("");
const activeTab = ref("MCP servers");
const theme = ref<"light" | "dark">("light");
/** Sticky top chrome: always visible; glass once scrolled past the top. */
const chromeGlass = ref(false);
/** Placeholder until login wires a real session. */
const currentUser = ref<CurrentUser>({
  id: null,
  displayName: "Display name",
  avatarUrl: null,
});

const userInitial = computed(() => {
  const n = currentUser.value.displayName.trim();
  return n ? n.charAt(0).toUpperCase() : "?";
});

let ws: WebSocket | null = null;
let reconnectTimer: ReturnType<typeof setTimeout> | null = null;
let intentionalClose = false;
let scrollTicking = false;

function onScrollChrome() {
  const y = window.scrollY || 0;
  chromeGlass.value = y > 12;
}

function onScrollRaf() {
  if (scrollTicking) return;
  scrollTicking = true;
  requestAnimationFrame(() => {
    onScrollChrome();
    scrollTicking = false;
  });
}

function normalizeTradingEnv(raw: string | undefined | null): "sim" | "live" | "" {
  const e = (raw || "").toLowerCase().trim();
  if (e === "sim" || e === "simulation" || e === "paper") return "sim";
  if (e === "live" || e === "prod" || e === "production" || e === "real") return "live";
  return "";
}

/** Effective md source: tick > hello/health mode. source=ctp is feed type, not 实盘. */
const mdSource = computed(() => {
  const s = (tick.value?.source || mdMode.value || health.value?.md?.mode || "").toLowerCase();
  if (s === "ctp") return "ctp";
  if (s === "mock") return "mock";
  return s;
});

const envLabel = computed(() => {
  // Prefer WS/health trading env (from hongyuan env_mode). CTP sim stays sim.
  const fromFeed = normalizeTradingEnv(feedEnv.value);
  if (fromFeed) return fromFeed;
  const fromHealth = normalizeTradingEnv(
    health.value?.env || health.value?.md?.trading_env || health.value?.md?.env_mode,
  );
  if (fromHealth) return fromHealth;
  if (mdSource.value === "mock") return "sim";
  return "—";
});

const envBadgeClass = computed(() => {
  if (wsState.value === "error") return "bad";
  if (envLabel.value === "live") return "live";
  if (envLabel.value === "sim") return "mock";
  return "";
});

const envBadgeText = computed(() => {
  if (wsState.value === "connecting") return "连接中";
  if (wsState.value === "error") return "中断";
  if (envLabel.value === "live") return "实盘";
  if (envLabel.value === "sim") return "仿真";
  return "SIM";
});

const mdSourceLabel = computed(() => {
  if (mdSource.value === "mock") return "mock";
  if (mdSource.value === "ctp") return "ctp";
  return mdSource.value || "";
});

function applyTheme(next: "light" | "dark") {
  theme.value = next;
  document.documentElement.setAttribute("data-theme", next);
  try {
    localStorage.setItem(THEME_KEY, next);
  } catch {
    /* ignore */
  }
}

function toggleTheme() {
  applyTheme(theme.value === "dark" ? "light" : "dark");
}

function initTheme() {
  let stored: string | null = null;
  try {
    stored = localStorage.getItem(THEME_KEY);
  } catch {
    stored = null;
  }
  if (stored === "light" || stored === "dark") {
    applyTheme(stored);
    return;
  }
  const prefersDark = window.matchMedia?.("(prefers-color-scheme: dark)")?.matches;
  applyTheme(prefersDark ? "dark" : "light");
}

const browseNav: NavItem[] = [
  { label: "Home", current: true, icon: "home" },
  { label: "MCP servers", count: 102, icon: "server" },
  { label: "Skills", count: 59, icon: "spark" },
  { label: "Agents", count: 55, icon: "bot" },
  { label: "Commands", count: 8, icon: "slash" },
  { label: "Hooks", count: 6, icon: "hook" },
  { label: "Settings", count: 4, icon: "gear" },
  { label: "Plugins", count: 7, icon: "plug" },
  { label: "Libraries", count: 15, icon: "lib" },
  { label: "Brokers", count: 24, icon: "broker" },
  { label: "Collections", count: 8, icon: "stack" },
];

const resourceNav: NavItem[] = [
  { label: "Learn", icon: "learn" },
  { label: "Community", icon: "users" },
  { label: "The Playbook", badge: "Ebook", icon: "book" },
];

const brokers: Broker[] = [
  { name: "TradingView", meta: "14 resources · Charts · Pine Script", letter: "TV", color: "#1e222d", light: false },
  { name: "Hyperliquid", meta: "11 resources · Perp DEX", letter: "H", color: "#97fce4" },
  { name: "Polymarket", meta: "7 resources · Prediction market", letter: "P", color: "#2e5cff" },
  { name: "Interactive Brokers", meta: "5 resources · Broker · Global", letter: "IB", color: "#d82128" },
  { name: "MetaTrader 5", meta: "5 resources · Platform · FX/CFD", letter: "M5", color: "#1a3a6b" },
  { name: "Alpaca", meta: "4 resources · Broker · US", letter: "A", color: "#f2c94c" },
  { name: "OKX", meta: "3 resources · Crypto exchange", letter: "OKX", color: "#eef1ec", light: true },
  { name: "Kalshi", meta: "3 resources · Prediction market", letter: "K", color: "#00a86b" },
];

const tabs = ["MCP servers", "Skills", "Agents", "Commands", "Hooks", "Settings", "Plugins"];

const startCards: Record<string, ResourceCard[]> = {
  "MCP servers": [
    {
      name: "Financial Datasets mcp-server",
      desc: "Prices, income statements, balance sheets and filings for 30,000+ tickers, shaped for agents.",
      official: true,
      trades: "read",
      stars: "2.3k",
    },
    {
      name: "agentkit",
      desc: "Give your agent its own wallet to hold, swap and pay on-chain.",
      official: true,
      trades: "live",
      stars: "1.4k",
    },
    {
      name: "alpaca-mcp-server",
      desc: "Trade stocks, ETFs, options and crypto on Alpaca in plain English. Start on the paper account.",
      official: true,
      trades: "live",
      stars: "1.1k",
    },
    {
      name: "kraken-cli",
      desc: "Kraken’s official CLI with a built-in MCP server for crypto, xStocks, FX and futures.",
      official: true,
      trades: "live",
      stars: "827",
    },
    {
      name: "OKX agent-trade-kit",
      desc: "OKX’s official server: spot, swaps, futures, options and grid bots.",
      official: true,
      trades: "live",
      stars: "525",
    },
    {
      name: "mcp_massive",
      desc: "Official Massive (ex-Polygon) server: stocks, options, FX, crypto, futures, news and Treasury yields.",
      official: true,
      trades: "read",
      stars: "405",
    },
    {
      name: "kite-mcp-server",
      desc: "Talk to your Zerodha account: holdings, positions, orders, P&L and live quotes. Free, hosted, login per session.",
      official: true,
      trades: "live",
      stars: "338",
    },
    {
      name: "Bitget agent_hub",
      desc: "Bitget’s official toolkit for Claude, Cursor and Codex.",
      official: true,
      trades: "live",
      stars: "238",
    },
  ],
  Skills: [
    {
      name: "honest-backtest",
      desc: "Rules for any backtest in any library: next-bar fills, costs, point-in-time universe, a hold-out and a fixed results table.",
      trades: "read",
      stars: "—",
    },
    {
      name: "paper-trading-runbook",
      desc: "From backtest to paper account: wiring, idempotent orders, a daily-loss kill switch and exit criteria before live.",
      trades: "paper",
      stars: "—",
    },
    {
      name: "position-sizing",
      desc: "Fixed-fractional, ATR, Kelly, volatility targeting and contract maths, with hard limits and the loss at the stop.",
      trades: "read",
      stars: "—",
    },
    {
      name: "strategy-from-paper",
      desc: "Turns a quant paper or thread into exact rules, labelled assumptions and a replication plan with out-of-sample tests.",
      trades: "read",
      stars: "—",
    },
  ],
  Agents: [
    {
      name: "TradingAgents",
      desc: "The reference multi-agent desk: analysts, researchers, a trader and risk managers that debate.",
      trades: "paper",
      stars: "124k",
    },
    {
      name: "virattt ai-hedge-fund",
      desc: "Investor-persona agents (Buffett, Munger, Burry…) that vote on trades. Education only.",
      trades: "paper",
      stars: "65k",
    },
    {
      name: "Vibe-Trading",
      desc: "Personal trading agent with a skills system: research, backtests and Pine export.",
      trades: "paper",
      stars: "39k",
    },
    {
      name: "awesome-claude-code-subagents",
      desc: "Includes quant-analyst, risk-manager and fintech-engineer subagents ready for Claude Code.",
      trades: "read",
      stars: "—",
    },
  ],
  Commands: [
    {
      name: "/backtest",
      desc: "Backtest an idea with next-bar fills, costs, an untouched hold-out and a written verdict.",
      trades: "read",
      stars: "—",
    },
    {
      name: "/position-size",
      desc: "Fixed-fractional, ATR and half-Kelly sizes side by side, with the loss at the stop.",
      trades: "read",
      stars: "—",
    },
    {
      name: "/risk-report",
      desc: "Exposure, concentration, VaR, drawdown, correlation and stress tests. Read-only.",
      trades: "read",
      stars: "—",
    },
    {
      name: "/walkforward",
      desc: "Walk-forward test: parameters picked on past data only, then stitched into one out-of-sample curve.",
      trades: "read",
      stars: "—",
    },
  ],
  Hooks: [
    {
      name: "paper-only-guard",
      desc: "Blocks every order-placing MCP tool unless you start Claude Code with QUANTS_LIVE=1.",
      trades: "read",
      stars: "—",
    },
    {
      name: "max-order-size",
      desc: "Stops any single order above a notional cap you set (default 1,000).",
      trades: "read",
      stars: "—",
    },
    {
      name: "api-key-leak-guard",
      desc: "Blocks broker, exchange and wallet secrets from being written into code or shell commands.",
      trades: "read",
      stars: "—",
    },
    {
      name: "lookahead-bias-check",
      desc: "Flags lines that can leak the future into a backtest and asks Claude to justify or fix each one.",
      trades: "read",
      stars: "—",
    },
  ],
  Settings: [
    {
      name: "trading-guardrails",
      desc: "All six mystabx hooks wired up in one settings file, with a 1,000 order cap and NYSE hours by default.",
      trades: "read",
      stars: "—",
    },
    {
      name: "broker-ask-first",
      desc: "Claude must ask before every call to your broker and exchange MCP servers, reads included.",
      trades: "read",
      stars: "—",
    },
    {
      name: "market-clock",
      desc: "Status line showing whether NYSE, NSE and your other markets are open.",
      trades: "read",
      stars: "—",
    },
    {
      name: "quant-sandbox",
      desc: "Research defaults: Python and pytest freely; .env, SSH keys, curl and git push are off-limits.",
      trades: "read",
      stars: "—",
    },
  ],
  Plugins: [
    {
      name: "financial-services",
      desc: "Anthropic’s own finance plugins: core analysis plus equity research, banking, PE and wealth workflows.",
      official: true,
      trades: "read",
      stars: "—",
    },
    {
      name: "Alpaca agentic marketplace",
      desc: "Alpaca’s plugin marketplace with its MCP servers and skills.",
      official: true,
      trades: "live",
      stars: "—",
    },
    {
      name: "eodhd-claude-skills",
      desc: "EODHD plugin: OAuth MCP with 80 tools for 150k tickers on 70+ exchanges, plus 7 workflow skills.",
      trades: "read",
      stars: "—",
    },
    {
      name: "claude-code-hooks",
      desc: "Guardrail hooks marketplace: block dangerous commands and protect secrets before Claude acts.",
      trades: "read",
      stars: "—",
    },
  ],
};

const guides: Guide[] = [
  { title: "Connect your Zerodha account to AI assistants with Kite MCP", source: "Zerodha" },
  { title: "How to connect Claude AI and ChatGPT to your IBKR account", source: "IBKR Campus" },
  { title: "AI agent-first brokerage: MCP and CLI", source: "Alpaca" },
  { title: "The TradingView MCP now speaks Pine Script", source: "TradingView" },
  { title: "Claude Code and Pine Script: skills, MCP, workflow", source: "TradersPost" },
];

const papers: Paper[] = [
  { title: "TradingAgents: Multi-agents LLM financial trading framework", id: "arXiv 2412.20138" },
  { title: "Agentic trading: when LLM agents meet financial markets", id: "arXiv 2605.19337" },
  { title: "Large language model agent in financial trading: a survey", id: "arXiv 2408.06361" },
  { title: "Execution realism and reproducibility in LLM-based trading systems", id: "arXiv 2606.08285" },
];

const visibleCards = computed(() => startCards[activeTab.value] || startCards["MCP servers"]);

const allLinkLabel = computed(() => {
  const map: Record<string, string> = {
    "MCP servers": "All 102 mcp servers →",
    Skills: "All 59 skills →",
    Agents: "All 55 agents →",
    Commands: "All 8 commands →",
    Hooks: "All 6 hooks →",
    Settings: "All 4 settings →",
    Plugins: "All 7 plugins →",
  };
  return map[activeTab.value] || "All →";
});

function fmt(n: number | null | undefined): string {
  if (n === null || n === undefined || Number.isNaN(n)) return "—";
  return Number.isInteger(n) ? String(n) : n.toFixed(2);
}

function tradesLabel(t: ResourceCard["trades"]): string {
  if (t === "live") return "Can trade live";
  if (t === "paper") return "Paper first";
  return "Read-only";
}

function tradesClass(t: ResourceCard["trades"]): string {
  if (t === "live") return "pill-live";
  if (t === "paper") return "pill-read";
  return "pill-read";
}

function clearReconnect() {
  if (reconnectTimer) {
    clearTimeout(reconnectTimer);
    reconnectTimer = null;
  }
}

function connectWs(inst: string) {
  clearReconnect();
  intentionalClose = false;
  if (ws) {
    ws.close();
    ws = null;
  }
  wsState.value = "connecting";
  wsDetail.value = `订阅 ${inst}…`;
  const proto = location.protocol === "https:" ? "wss" : "ws";
  const url = `${proto}://${location.host}/ws/md?inst=${encodeURIComponent(inst)}`;
  ws = new WebSocket(url);

  ws.onopen = () => {
    wsDetail.value = "已连接，等待行情…";
  };

  ws.onmessage = (ev) => {
    try {
      const body = JSON.parse(String(ev.data)) as WsEnvelope;
      const type = body.type;
      const data = body.data || {};
      if (body.env) feedEnv.value = body.env;
      if (type === "hello") {
        if (data.mode) mdMode.value = data.mode;
        if (data.corn_main) cornInst.value = data.corn_main;
        wsDetail.value = data.note || data.mode || "已连接";
        return;
      }
      if (type === "tick") {
        tick.value = data as Tick;
        wsState.value = "live";
        if (data.source) mdMode.value = data.source;
        return;
      }
    } catch {
      wsState.value = "error";
      wsDetail.value = "消息解析失败";
    }
  };

  ws.onerror = () => {
    wsState.value = "error";
    wsDetail.value = "WebSocket 错误";
  };

  ws.onclose = () => {
    ws = null;
    if (intentionalClose) return;
    wsState.value = "error";
    wsDetail.value = "WebSocket 断开，重连中…";
    reconnectTimer = setTimeout(() => connectWs(cornInst.value), 1500);
  };
}

onMounted(async () => {
  initTheme();
  window.addEventListener("scroll", onScrollRaf, { passive: true });
  onScrollChrome();
  try {
    const res = await fetch("/api/health");
    const body = (await res.json()) as Health;
    health.value = body;
    if (res.ok && body.ok) {
      if (body.md?.corn_main) cornInst.value = body.md.corn_main;
      if (body.md?.mode) mdMode.value = body.md.mode;
      if (body.env || body.md?.trading_env || body.md?.env_mode) {
        feedEnv.value = body.env || body.md?.trading_env || body.md?.env_mode || "";
      }
    }
  } catch {
    /* health optional for layout clone */
  }
  connectWs(cornInst.value);
});

onUnmounted(() => {
  window.removeEventListener("scroll", onScrollRaf);
  intentionalClose = true;
  clearReconnect();
  if (ws) {
    ws.close();
    ws = null;
  }
});
</script>

<template>
  <div class="app-shell">
    <aside class="side" aria-label="Browse">
      <div class="side-top" :class="{ 'is-glass': chromeGlass }">
        <a class="brand" href="#" aria-label="mystabx home">
          <img
            class="brand-wordmark"
            :src="theme === 'dark' ? '/brand-wordmark-light.png' : '/brand-wordmark-dark.png'"
            alt="mystabx"
            height="28"
          />
        </a>
      </div>

      <nav class="side-nav">
        <a
          v-for="item in browseNav.slice(0, 1)"
          :key="item.label"
          class="side-a"
          href="#"
          :aria-current="item.current ? 'page' : undefined"
        >
          <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
            <path d="m3 11 9-8 9 8M5 9.5V21h14V9.5" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
          {{ item.label }}
        </a>

        <div class="side-h">Browse</div>
        <a v-for="item in browseNav.slice(1)" :key="item.label" class="side-a" href="#">
          <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
            <rect v-if="item.icon === 'server'" x="3" y="4" width="18" height="6" rx="1" />
            <rect v-if="item.icon === 'server'" x="3" y="14" width="18" height="6" rx="1" />
            <path v-if="item.icon === 'spark'" d="M12 3v4M12 17v4M3 12h4M17 12h4M5.6 5.6l2.8 2.8M15.6 15.6l2.8 2.8M18.4 5.6l-2.8 2.8M8.4 15.6l-2.8 2.8" stroke-linecap="round" />
            <circle v-if="item.icon === 'bot'" cx="12" cy="10" r="3" />
            <path v-if="item.icon === 'bot'" d="M5 20c1.5-3 4-4.5 7-4.5S17.5 17 19 20" stroke-linecap="round" />
            <path v-if="item.icon === 'slash'" d="M8 18 16 6" stroke-linecap="round" />
            <path v-if="item.icon === 'hook'" d="M10 4v8a4 4 0 1 0 4 4" stroke-linecap="round" />
            <circle v-if="item.icon === 'gear'" cx="12" cy="12" r="3" />
            <path v-if="item.icon === 'gear'" d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4" stroke-linecap="round" />
            <path v-if="item.icon === 'plug'" d="M9 7v5M15 7v5M7 12h10v2a5 5 0 0 1-10 0v-2Z" stroke-linecap="round" stroke-linejoin="round" />
            <path v-if="item.icon === 'lib'" d="M4 5h5v14H4zM10 5h5v14h-5zM16 5h4v14h-4z" />
            <path v-if="item.icon === 'broker'" d="M4 19h16M6 19V9l6-4 6 4v10" stroke-linecap="round" stroke-linejoin="round" />
            <path v-if="item.icon === 'stack'" d="M4 8l8-4 8 4-8 4-8-4Zm0 5 8 4 8-4M4 17l8 4 8-4" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
          {{ item.label }}
          <span v-if="item.count != null" class="side-n">{{ item.count }}</span>
        </a>

        <div class="side-h">Resources</div>
        <a v-for="item in resourceNav" :key="item.label" class="side-a" href="#">
          <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
            <path v-if="item.icon === 'learn'" d="M4 6a8 5 0 0 1 8 0 8 5 0 0 1 8 0v12a8 5 0 0 0-8 0 8 5 0 0 0-8 0V6Z" stroke-linejoin="round" />
            <path v-if="item.icon === 'users'" d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2M16 3.1a4 4 0 0 1 0 7.8M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8Z" stroke-linecap="round" />
            <path v-if="item.icon === 'book'" d="M5 4h11a3 3 0 0 1 3 3v13H8a3 3 0 0 0-3 3V4Z" stroke-linejoin="round" />
          </svg>
          {{ item.label }}
          <span v-if="item.badge" class="side-new">{{ item.badge }}</span>
        </a>

        <a class="side-book" href="#">
          <b>The Claude Quant Playbook</b>
          <span>118 pages, a tested Python project, 150 prompts and 3 Claude Skills.</span>
          <em>
            Get the ebook
            <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
              <path d="M5 12h14M13 6l6 6-6 6" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
          </em>
        </a>
      </nav>

      <div class="side-foot">
        <!-- Stub: upgrade / guide promo slot above the user pill. -->
        <a class="side-promo" href="#/playbook" aria-label="升级与搭建指南（占位）">
          <b>Upgrade &amp; guide</b>
          <span>从零搭建期货量化系统：仿真 → 实盘前检查。占位推广位，后续接 The Mystabx Playbook。</span>
          <em>
            Open guide
            <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
              <path d="M5 12h14M13 6l6 6-6 6" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
          </em>
        </a>
        <!-- Stub: reserved for logged-in user (avatar + display name). -->
        <button
          type="button"
          class="user-pill"
          aria-disabled="true"
          :aria-label="`当前用户 ${currentUser.displayName}`"
          title="登录后显示用户信息（占位）"
        >
          <img
            v-if="currentUser.avatarUrl"
            class="av"
            :src="currentUser.avatarUrl"
            width="24"
            height="24"
            alt=""
          />
          <span v-else class="av user-av-fallback" aria-hidden="true">{{ userInitial }}</span>
          <span class="user-name">{{ currentUser.displayName }}</span>
        </button>
      </div>
    </aside>

    <div class="main">
      <header
        class="head"
        :class="{ 'is-glass': chromeGlass }"
      >
        <button class="search-btn" type="button" aria-label="Search">
          <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
            <circle cx="11" cy="11" r="7" />
            <path d="m20 20-3.5-3.5" stroke-linecap="round" />
          </svg>
          <span class="lbl"><span class="lbl-long">Search MCPs, skills, brokers…</span></span>
          <kbd>⌘K</kbd>
        </button>

        <div class="head-end">
          <div
            class="quote-chip env-chip"
            :title="wsDetail + (mdSourceLabel ? ` · md ${mdSourceLabel}` : '')"
            aria-live="polite"
            aria-label="当前运行环境"
          >
            <span class="q-label">环境</span>
            <span class="q-last">{{ envLabel }}</span>
            <span class="q-badge" :class="envBadgeClass">{{ envBadgeText }}</span>
            <span v-if="mdSourceLabel" class="q-detail">md·{{ mdSourceLabel }}</span>
          </div>

          <button
            class="theme-btn"
            type="button"
            :aria-label="theme === 'dark' ? '切换到浅色主题' : '切换到深色主题'"
            @click="toggleTheme"
          >
            <!-- Dark: show sun (switch to light). Light: show moon (switch to dark). -->
            <svg
              v-if="theme === 'dark'"
              class="theme-icon"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="1.8"
              stroke-linecap="round"
              aria-hidden="true"
            >
              <circle cx="12" cy="12" r="3.6" />
              <path d="M12 2.75v2.1M12 19.15v2.1M4.55 4.55l1.5 1.5M17.95 17.95l1.5 1.5M2.75 12h2.1M19.15 12h2.1M4.55 19.45l1.5-1.5M17.95 6.05l1.5-1.5" />
            </svg>
            <svg
              v-else
              class="theme-icon"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="1.8"
              stroke-linecap="round"
              stroke-linejoin="round"
              aria-hidden="true"
            >
              <path d="M20.2 14.05A7.85 7.85 0 0 1 9.95 3.8 8.6 8.6 0 1 0 20.2 14.05Z" />
            </svg>
          </button>
          <a
            class="btn btn-sm gh-pill"
            href="https://github.com/mystabx/mystabx"
            target="_blank"
            rel="noopener"
          >
            <svg class="gh-mark" viewBox="0 0 16 16" aria-hidden="true">
              <path
                fill="currentColor"
                d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27s1.36.09 2 .27c1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8Z"
              />
            </svg>
            @mystabx
          </a>
        </div>
      </header>

      <div class="page">
        <main class="content">
          <section class="hero" aria-labelledby="hero-h">
            <div class="hero-tile">
              <div class="hero-copy">
                <p class="hero-kicker">期货量化 · 开源参考实现</p>
                <h1 id="hero-h">面向开发者与学习者的期货量化系统搭建知识库</h1>
                <div class="hero-lede">
                  <p>
                    mystabx 帮助你了解并动手搭建国内期货市场（CTP）量化交易系统的技术架构。
                    参考实现包含 CTP 行情网关 <code>mystabx-md-feed</code>、C++
                    <code>server_api</code>（REST / WebSocket）与 Vue
                    研究界面；本地可切换模拟 / 仿真行情，按架构自行扩展策略、风控与回测。
                  </p>
                </div>
                <div class="hero-features" aria-label="参考技术栈">
                  <div class="hero-feature">
                    <span class="hero-feature-n">CTP</span>
                    <span class="hero-feature-l">行情网关</span>
                  </div>
                  <div class="hero-feature">
                    <span class="hero-feature-n">C++</span>
                    <span class="hero-feature-l">server_api</span>
                  </div>
                  <div class="hero-feature">
                    <span class="hero-feature-n">Vue</span>
                    <span class="hero-feature-l">研究界面</span>
                  </div>
                  <div class="hero-feature">
                    <span class="hero-feature-n">2</span>
                    <span class="hero-feature-l">模拟 / 仿真</span>
                  </div>
                </div>
                <p class="hero-disclaimer">
                  本站内容仅用于技术学习与研究，不构成任何投资建议，不提供代客理财、交易信号或收益承诺。期货交易具有风险，入市需谨慎。
                </p>
              </div>
              <div class="hero-visual">
                <div class="hero-logo-panel">
                  <img
                    class="brand-hero-wordmark"
                    :src="theme === 'dark' ? '/brand-wordmark-light.png' : '/brand-wordmark-dark.png'"
                    alt="mystabx"
                  />
                </div>
              </div>
            </div>
          </section>

          <section class="sec" aria-labelledby="h-brokers">
            <div class="sec-h">
              <div>
                <h2 id="h-brokers">Brokers &amp; platforms</h2>
                <p>Official servers and everything the community built for each one</p>
              </div>
              <a class="sec-more" href="#">
                All brokers
                <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
                  <path d="M5 12h14M13 6l6 6-6 6" stroke-linecap="round" stroke-linejoin="round" />
                </svg>
              </a>
            </div>

            <div class="grid-4">
              <a v-for="b in brokers" :key="b.name" class="broker-card" href="#">
                <span
                  class="logo-tile"
                  :class="{ light: b.light || b.color === '#97fce4' || b.color === '#f2c94c' }"
                  :style="{ '--brand': b.color, background: b.color, color: b.light || b.color === '#97fce4' || b.color === '#f2c94c' ? '#15201b' : '#fff' }"
                >
                  {{ b.letter }}
                </span>
                <div>
                  <b>{{ b.name }}</b>
                  <span>{{ b.meta }}</span>
                </div>
              </a>
            </div>
          </section>

          <section class="sec" aria-labelledby="h-start">
            <div class="sec-h">
              <div>
                <h2 id="h-start">Start here</h2>
                <p>Our own components and official servers first, then the most-starred community picks</p>
              </div>
            </div>

            <div class="tabs" role="tablist" aria-label="Start here categories">
              <button
                v-for="tab in tabs"
                :key="tab"
                class="tab"
                type="button"
                role="tab"
                :aria-selected="activeTab === tab"
                @click="activeTab = tab"
              >
                {{ tab }}
              </button>
            </div>

            <div class="grid-4">
              <article v-for="card in visibleCards" :key="card.name" class="card">
                <div class="card-name">{{ card.name }}</div>
                <p class="card-desc">{{ card.desc }}</p>
                <div class="card-foot">
                  <span v-if="card.official" class="pill pill-official">Official</span>
                  <span class="pill" :class="tradesClass(card.trades)">{{ tradesLabel(card.trades) }}</span>
                  <span class="card-stars">
                    <svg class="icon" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
                      <path d="m12 3.2 2.4 4.9 5.4.8-3.9 3.8.9 5.4L12 15.6 7.2 18.1l.9-5.4L4.2 8.9l5.4-.8L12 3.2Z" />
                    </svg>
                    {{ card.stars }}
                  </span>
                </div>
              </article>
            </div>

            <p style="margin-top: 12px">
              <a class="sec-more" href="#">{{ allLinkLabel }}</a>
            </p>
          </section>

          <section class="promo-band" aria-labelledby="book-h">
            <img src="/playbook-cover.webp" width="150" height="214" alt="The Claude Quant Playbook cover" />
            <div>
              <p class="eyebrow">From the maker of mystabx · ebook + code</p>
              <h2 id="book-h">The Claude <em>Quant</em> Playbook</h2>
              <p>
                Build, test and run your own trading systems with Claude and Claude Code. 118 pages, a
                tested Python project, 150 prompts, 3 Claude Skills and a trade journal. Beginner to
                advanced, and every system ends in paper trading.
              </p>
              <div class="chips">
                <span><b>118</b> pages</span>
                <span><b>Tested</b> Python project</span>
                <span><b>150</b> prompts</span>
                <span><b>3</b> Claude Skills</span>
                <span>Trade journal</span>
              </div>
              <div class="cta">
                <a class="btn btn-primary" href="#">
                  Download ebook
                  <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
                    <path d="M5 12h14M13 6l6 6-6 6" stroke-linecap="round" stroke-linejoin="round" />
                  </svg>
                </a>
                <a class="sec-more" href="#">See what’s inside</a>
              </div>
            </div>
          </section>
        </main>

        <aside class="rail" aria-label="More">
          <div class="rail-in">
            <a class="rail-card rail-book" href="#">
              <img src="/playbook-cover.webp" width="64" height="91" alt="" />
              <div>
                <b>The Claude Quant Playbook</b>
                <small>Ebook + code · instant download</small>
                <small style="color: var(--accent); font-weight: 600; margin-top: 6px; display: inline-flex; align-items: center; gap: 4px">
                  See inside
                  <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
                    <path d="M5 12h14M13 6l6 6-6 6" stroke-linecap="round" stroke-linejoin="round" />
                  </svg>
                </small>
              </div>
            </a>

            <div class="rail-card">
              <h3>Setup guides <a href="#">all →</a></h3>
              <div class="rail-list">
                <a v-for="g in guides" :key="g.title" href="#">
                  {{ g.title }}
                  <small>{{ g.source }}</small>
                </a>
              </div>
            </div>

            <div class="rail-card">
              <h3>Papers <a href="#">all →</a></h3>
              <div class="rail-list">
                <a v-for="p in papers" :key="p.id" href="#">
                  {{ p.title }}
                  <small>{{ p.id }}</small>
                </a>
              </div>
            </div>
          </div>
        </aside>
      </div>

      <footer class="foot">
        <div class="foot-row">
          <a class="x-line" href="https://github.com/mystabx/mystabx" target="_blank" rel="noopener">
            <img class="av" src="/mystabx-lettermark-64.png" width="24" height="24" alt="" />
            Made by @mystabx
          </a>
          <nav aria-label="Footer">
            <a href="https://github.com/mystabx/mystabx" target="_blank" rel="noopener">GitHub</a>
            <a href="https://github.com/mystabx/mystabx/blob/main/LICENSE" target="_blank" rel="noopener">License</a>
          </nav>
        </div>
      </footer>
    </div>
  </div>
</template>
