<script setup lang="ts">
import { computed, ref } from "vue";
import { RouterLink } from "vue-router";
import PaidContentCard from "../../../components/home/PaidContentCard.vue";
import {
  envLabel,
  envPillClass,
  homeBrokers,
  sourceLabel,
  startCards,
  startTabs,
  type StartTabId,
} from "../../../data/home-discover";
import { useMembership } from "../../../composables/useMembership";
import { useTheme } from "../../../composables/useTheme";

const { theme } = useTheme();
const { openUpgrade } = useMembership();

const activeTab = ref<StartTabId>("guides");
const visibleTabs = startTabs.filter((t) => t.visibility !== "off");

const visibleCards = computed(() => startCards[activeTab.value] || []);
const activeTabMeta = computed(() => visibleTabs.find((t) => t.id === activeTab.value));

const allLinkLabel = computed(() => {
  const t = activeTabMeta.value;
  if (!t) return "全部 →";
  if (t.visibility === "soon") return `查看${t.label}（规划中）→`;
  return `全部 ${t.count} 个${t.label} →`;
});

const railGuides = [
  { title: "本地启动参考实现", source: "本站" },
  { title: "接 CTP 行情", source: "本站" },
  { title: "行情 WebSocket 接入", source: "本站" },
  { title: "仿真交易闭环", source: "本站" },
];

const railDocs = [
  { title: "产品设计 · 侧栏 IA", id: "docs/product-design.md" },
  { title: "架构设计", id: "docs/architecture.md" },
  { title: "宏源 CTP 对接", id: "docs/brokers/ctp-hongyuan.md" },
  { title: "行情 WebSocket 合同", id: "docs/marketdata/ctp-md-ws.md" },
];

function selectTab(id: StartTabId, soon: boolean) {
  if (soon && id === "api") {
    activeTab.value = id;
    return;
  }
  activeTab.value = id;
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
            <h2 id="h-brokers">柜台接入</h2>
            <p>期货公司、仿真柜台与交易所的 CTP 接入知识，以及本仓库参考实现</p>
          </div>
          <RouterLink class="sec-more" :to="{ name: 'brokers' }">
            全部柜台
            <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
              <path d="M5 12h14M13 6l6 6-6 6" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
          </RouterLink>
        </div>

        <div class="grid-4">
          <a
            v-for="b in homeBrokers"
            :key="b.id"
            class="broker-card"
            :href="b.href"
          >
            <span
              class="logo-tile"
              :class="{ light: b.light }"
              :style="{
                background: b.color,
                color: b.light ? '#15201b' : '#fff',
              }"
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
            <h2 id="h-start">从这里开始</h2>
            <p>按目录精选期货量化系统搭建的入门内容：先看本仓库参考实现与官方文档</p>
          </div>
        </div>

        <div class="tabs" role="tablist" aria-label="从这里开始">
          <button
            v-for="tab in visibleTabs"
            :key="tab.id"
            class="tab"
            type="button"
            role="tab"
            :aria-selected="activeTab === tab.id"
            :class="{ soon: tab.visibility === 'soon' }"
            @click="selectTab(tab.id, tab.visibility === 'soon')"
          >
            {{ tab.label }}
            <small v-if="tab.visibility === 'soon'">规划中</small>
          </button>
        </div>

        <div v-if="activeTab === 'api' && !visibleCards.length" class="start-empty">
          <p>本站 REST / WS 合同整理中。</p>
          <RouterLink class="sec-more" :to="{ name: 'api' }">查看接口约定（规划中）→</RouterLink>
        </div>

        <div v-else class="grid-4">
          <a v-for="card in visibleCards" :key="card.id" class="card" :href="card.href">
            <div class="card-name">{{ card.name }}</div>
            <p class="card-desc">{{ card.desc }}</p>
            <div class="card-foot">
              <span class="pill pill-official">{{ sourceLabel(card.source) }}</span>
              <span class="pill" :class="envPillClass(card.env)">{{ envLabel(card.env) }}</span>
              <span v-if="card.recommended" class="pill pill-rec">推荐</span>
            </div>
          </a>
        </div>

        <p style="margin-top: 12px">
          <a class="sec-more" :href="`#/${activeTab}`">{{ allLinkLabel }}</a>
        </p>
      </section>

      <PaidContentCard @primary="openUpgrade" />
    </main>

    <aside class="rail" aria-label="More">
      <div class="rail-in">
        <PaidContentCard
          variant="compact"
          description="搭建手册精选与会员权益入口。"
          primary-label="升级权益"
          secondary-label="手册 →"
          @primary="openUpgrade"
        />

        <div class="rail-card">
          <h3>搭建指南 <RouterLink :to="{ name: 'guides' }">all →</RouterLink></h3>
          <div class="rail-list">
            <a v-for="g in railGuides" :key="g.title" href="#/guides">
              {{ g.title }}
              <small>{{ g.source }}</small>
            </a>
          </div>
        </div>

        <div class="rail-card">
          <h3>文档 <a href="https://github.com/mystabx/mystabx/tree/main/docs" target="_blank" rel="noopener">all →</a></h3>
          <div class="rail-list">
            <a
              v-for="p in railDocs"
              :key="p.id"
              :href="`https://github.com/mystabx/mystabx/blob/main/${p.id}`"
              target="_blank"
              rel="noopener"
            >
              {{ p.title }}
              <small>{{ p.id }}</small>
            </a>
          </div>
        </div>
      </div>
    </aside>
  </div>
</template>
