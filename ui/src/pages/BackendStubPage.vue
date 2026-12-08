<script setup lang="ts">
import { computed } from "vue";
import { RouterLink, useRoute } from "vue-router";
import { backendHomeNav, backendNav, iaLabels } from "../components/nav/navConfig";

const route = useRoute();

const item = computed(
  () =>
    backendNav.find((n) => n.routeName === route.name || n.slug === route.name) || null,
);

const title = computed(
  () =>
    item.value?.label ||
    iaLabels[String(route.name)] ||
    String(route.meta.title || route.name),
);

const hashPath = computed(() => item.value?.path || String(route.path || ""));
</script>

<template>
  <div class="page">
    <main class="content backend-stub">
      <div class="bh-pane">
        <header class="bh-head">
          <p class="hero-kicker">量化平台演示 · 后台</p>
          <h1>{{ title }}</h1>
          <p class="lede">
            「{{ title }}」为<strong>后台</strong>固定菜单占位（
            <code>#{{ hashPath }}</code>
            ）。与<strong>门户</strong> docs 目录浏览无关；同壳层
            <code>AppShell</code>
            ，侧栏菜单见 product-design §12。真实面板后续接入。
          </p>
        </header>

        <div class="bh-surface" aria-hidden="true"></div>

        <p class="bh-back">
          <RouterLink :to="{ name: backendHomeNav.routeName || 'backend-home' }"
            >← 返回工作台</RouterLink
          >
        </p>
      </div>
    </main>
  </div>
</template>

<style scoped>
.backend-stub {
  flex: 1;
  min-height: 0;
  width: 100%;
}

.bh-pane {
  box-sizing: border-box;
  width: 100%;
  min-height: 100%;
  flex: 1;
  display: flex;
  flex-direction: column;
  gap: 20px;
  padding: 20px var(--gutter) 28px;
}

.bh-head h1 {
  font-family: var(--font-display);
  font-size: clamp(1.6rem, 2.4vw, 2rem);
  letter-spacing: -0.02em;
  margin: 6px 0 12px;
}

.lede {
  color: var(--ink-2);
  line-height: 1.55;
  font-size: 14.5px;
  margin: 0;
  max-width: 72ch;
}

.lede code {
  font-family: var(--font-code);
  font-size: 12.5px;
  background: var(--code-bg);
  padding: 1px 5px;
  border-radius: 4px;
}

.bh-surface {
  flex: 1 1 auto;
  min-height: 180px;
  width: 100%;
  border: 1px dashed color-mix(in srgb, var(--rule) 85%, transparent);
  border-radius: calc(var(--r-md) + 2px);
  background: color-mix(in srgb, var(--sunken) 70%, var(--surface));
}

.bh-back {
  margin: 0;
  font-size: 13px;
}

.bh-back a {
  color: var(--accent);
  text-decoration: none;
  font-weight: 600;
}

.bh-back a:hover {
  text-decoration: underline;
}
</style>
