<script setup lang="ts">
import { computed, ref } from "vue";
import { useTheme } from "../composables/useTheme";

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

const { theme } = useTheme();
const activeTab = ref("MCP servers");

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
</script>

<template>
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
</template>
