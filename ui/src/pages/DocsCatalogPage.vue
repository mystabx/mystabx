<script setup lang="ts">
import { computed, ref, watch } from "vue";
import { RouterLink, useRoute } from "vue-router";
import { fetchDocsList, type DocsFileMeta } from "../api/docs";
import { iaLabels } from "../components/nav/navConfig";

const route = useRoute();
const slug = computed(() => String(route.params.slug || route.name || ""));
const title = computed(() => iaLabels[slug.value] || slug.value);

const loading = ref(true);
const error = ref("");
const files = ref<DocsFileMeta[]>([]);

async function load() {
  loading.value = true;
  error.value = "";
  const data = await fetchDocsList(slug.value);
  if (!data) {
    files.value = [];
    error.value = "无法加载目录（API 未就绪或 slug 未知）。";
  } else {
    files.value = data.files || [];
  }
  loading.value = false;
}

watch(slug, () => {
  void load();
}, { immediate: true });
</script>

<template>
  <div class="page">
    <main class="content docs-catalog">
      <p class="hero-kicker">知识平台 · 浏览</p>
      <h1>{{ title }}</h1>
      <p class="lede">
        对应仓库目录 <code>docs/{{ slug }}/</code>。点击文件在门户内渲染 markdown。
      </p>

      <p v-if="loading" class="docs-status">加载中…</p>
      <p v-else-if="error" class="docs-status is-err">{{ error }}</p>
      <p v-else-if="!files.length" class="docs-status">该目录暂无 markdown。</p>
      <ul v-else class="docs-list" role="list">
        <li v-for="f in files" :key="f.name">
          <RouterLink
            class="docs-row"
            :to="{ name: 'docs-article', params: { slug, name: f.name } }"
          >
            <span class="docs-row-title">{{ f.title }}</span>
            <span class="docs-row-file">{{ f.file }}</span>
          </RouterLink>
        </li>
      </ul>
    </main>
  </div>
</template>

<style scoped>
.docs-catalog {
  padding: 28px var(--gutter) 48px;
  max-width: 760px;
}
.docs-catalog h1 {
  font-family: var(--font-display);
  font-size: clamp(1.6rem, 2.4vw, 2rem);
  letter-spacing: -0.02em;
  margin: 6px 0 12px;
}
.lede {
  color: var(--ink-2);
  line-height: 1.55;
  font-size: 14.5px;
  margin: 0 0 22px;
}
.lede code {
  font-family: var(--font-code);
  font-size: 12.5px;
  background: var(--code-bg);
  padding: 1px 5px;
  border-radius: 4px;
}
.docs-status {
  color: var(--muted);
  font-size: 14px;
}
.docs-status.is-err {
  color: var(--danger, #b42318);
}
.docs-list {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
  gap: 8px;
}
.docs-row {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 16px;
  padding: 12px 14px;
  border: 1px solid color-mix(in srgb, var(--rule) 80%, transparent);
  border-radius: calc(var(--r-md) + 2px);
  background: color-mix(in srgb, var(--surface) 88%, var(--sunken));
  transition: border-color 0.15s ease, background 0.15s ease;
}
.docs-row:hover {
  border-color: color-mix(in srgb, var(--accent) 45%, var(--rule));
  background: color-mix(in srgb, var(--surface) 96%, var(--accent));
}
.docs-row-title {
  font-weight: 650;
  font-size: 14.5px;
}
.docs-row-file {
  font-family: var(--font-code);
  font-size: 12px;
  color: var(--muted);
  flex: none;
}
</style>
