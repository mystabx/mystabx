<script setup lang="ts">
import { computed } from "vue";
import { useRoute } from "vue-router";
import { iaLabels } from "../components/nav/navConfig";

const route = useRoute();
const title = computed(() => iaLabels[String(route.name)] || String(route.meta.title || route.name));
const slug = computed(() => String(route.name || ""));
</script>

<template>
  <div class="page">
    <main class="content placeholder-page">
      <p class="hero-kicker">知识目录 · 占位</p>
      <h1>{{ title }}</h1>
      <p class="lede">
        「{{ title }}」页面壳已挂路由 <code>#/{{ slug }}</code>。内容按
        <code>docs/product-design.md</code> §10 / §11 后续填充。
      </p>
    </main>
  </div>
</template>

<style scoped>
.placeholder-page {
  padding: 28px var(--gutter) 48px;
  max-width: 720px;
}
.placeholder-page h1 {
  font-family: var(--font-display);
  font-size: clamp(1.6rem, 2.4vw, 2rem);
  letter-spacing: -0.02em;
  margin: 6px 0 12px;
}
.lede {
  color: var(--ink-2);
  line-height: 1.55;
  font-size: 14.5px;
}
.lede code {
  font-family: var(--font-code);
  font-size: 12.5px;
  background: var(--code-bg);
  padding: 1px 5px;
  border-radius: 4px;
}
</style>
