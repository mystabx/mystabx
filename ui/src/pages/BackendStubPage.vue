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
      <p class="hero-kicker">量化平台演示 · 后台</p>
      <h1>{{ title }}</h1>
      <p class="lede">
        「{{ title }}」为<strong>后台</strong>固定菜单占位（
        <code>#{{ hashPath }}</code>
        ）。与<strong>门户</strong> docs 目录浏览无关；同壳层
        <code>AppShell</code>
        ，侧栏菜单见 product-design §12。真实面板后续接入。
      </p>

      <p class="bh-back">
        <RouterLink :to="{ name: backendHomeNav.routeName || 'backend-home' }"
          >← 返回工作台</RouterLink
        >
      </p>
    </main>
  </div>
</template>

<style scoped>
.backend-stub {
  padding: 28px var(--gutter) 48px;
  max-width: 720px;
}

.backend-stub h1 {
  font-family: var(--font-display);
  font-size: clamp(1.6rem, 2.4vw, 2rem);
  letter-spacing: -0.02em;
  margin: 6px 0 12px;
}

.lede {
  color: var(--ink-2);
  line-height: 1.55;
  font-size: 14.5px;
  margin: 0 0 20px;
}

.lede code {
  font-family: var(--font-code);
  font-size: 12.5px;
  background: var(--code-bg);
  padding: 1px 5px;
  border-radius: 4px;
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
