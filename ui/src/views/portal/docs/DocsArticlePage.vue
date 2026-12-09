<script setup lang="ts">
import { computed, ref, watch } from "vue";
import { RouterLink, useRoute } from "vue-router";
import { fetchDocsArticle } from "../../../api/docs";
import { iaLabels } from "../../../components/nav/navConfig";
import { renderMarkdown } from "../../../lib/renderMarkdown";

const route = useRoute();
const slug = computed(() => String(route.params.slug || ""));
const name = computed(() => String(route.params.name || ""));
const section = computed(() => iaLabels[slug.value] || slug.value);

const loading = ref(true);
const error = ref("");
const title = ref("");
const html = ref("");

async function load() {
  loading.value = true;
  error.value = "";
  html.value = "";
  const data = await fetchDocsArticle(slug.value, name.value);
  if (!data) {
    title.value = name.value;
    error.value = "文档不存在或 API 未就绪。";
  } else {
    title.value = data.title || data.name;
    html.value = renderMarkdown(data.content || "", {
      basePath: `/docs/${slug.value}`,
    });
  }
  loading.value = false;
}

watch([slug, name], () => {
  void load();
}, { immediate: true });
</script>

<template>
  <div class="page">
    <main class="content docs-article">
      <nav class="docs-crumb" aria-label="面包屑">
        <RouterLink :to="{ name: slug }">{{ section }}</RouterLink>
        <span aria-hidden="true">/</span>
        <span>{{ title || name }}</span>
      </nav>

      <p v-if="loading" class="docs-status">加载中…</p>
      <template v-else-if="error">
        <h1>{{ title || name }}</h1>
        <p class="docs-status is-err">{{ error }}</p>
      </template>
      <article v-else class="md-body" v-html="html" />
    </main>
  </div>
</template>

<style scoped>
.docs-article {
  padding: 24px var(--gutter) 56px;
  max-width: 780px;
}
.docs-crumb {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  align-items: center;
  font-size: 13px;
  color: var(--muted);
  margin-bottom: 16px;
}
.docs-crumb a {
  color: var(--accent);
  font-weight: 600;
}
.docs-crumb a:hover {
  text-decoration: underline;
}
.docs-status {
  color: var(--muted);
  font-size: 14px;
}
.docs-status.is-err {
  color: var(--danger, #b42318);
}
.md-body {
  font-size: 14.5px;
  line-height: 1.65;
  color: var(--ink);
}
.md-body :deep(h1),
.md-body :deep(h2),
.md-body :deep(h3) {
  font-family: var(--font-display);
  letter-spacing: -0.02em;
  margin: 1.25em 0 0.5em;
  line-height: 1.2;
}
.md-body :deep(h1) {
  font-size: clamp(1.55rem, 2.3vw, 1.95rem);
  margin-top: 0;
}
.md-body :deep(h2) {
  font-size: 1.25rem;
}
.md-body :deep(h3) {
  font-size: 1.05rem;
}
.md-body :deep(p),
.md-body :deep(ul),
.md-body :deep(ol) {
  margin: 0 0 0.9em;
}
.md-body :deep(ul),
.md-body :deep(ol) {
  padding-left: 1.35em;
}
.md-body :deep(a) {
  color: var(--accent);
  text-decoration: underline;
  text-underline-offset: 2px;
}
.md-body :deep(code) {
  font-family: var(--font-code);
  font-size: 0.88em;
  background: var(--code-bg);
  padding: 1px 5px;
  border-radius: 4px;
}
.md-body :deep(pre) {
  overflow-x: auto;
  padding: 12px 14px;
  border-radius: calc(var(--r-md) + 2px);
  background: color-mix(in srgb, var(--sunken) 88%, var(--surface));
  border: 1px solid color-mix(in srgb, var(--rule) 75%, transparent);
  margin: 0 0 1em;
}
.md-body :deep(pre code) {
  background: transparent;
  padding: 0;
  font-size: 12.5px;
}
.md-body :deep(table) {
  width: 100%;
  border-collapse: collapse;
  table-layout: auto;
  font-size: 13px;
  margin: 0 0 1em;
  table-layout: auto;
}
.md-body :deep(th),
.md-body :deep(td) {
  border: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
  padding: 6px 10px;
  text-align: left;
  vertical-align: top;
  /* CJK: avoid breaking between every character when squeezed. */
  word-break: keep-all;
  overflow-wrap: anywhere;
  line-break: strict;
}
/* Key/label column: 版本/日期/状态 stay horizontal. */
.md-body :deep(tr > :first-child) {
  white-space: nowrap;
  word-break: keep-all;
  overflow-wrap: normal;
  line-break: strict;
  min-width: 4.5em;
  width: 1%;
}
/* First column: keep CJK (项/类型/版本…) horizontal — avoid per-glyph vertical stack. */
.md-body :deep(th:first-child),
.md-body :deep(td:first-child) {
  white-space: nowrap;
  word-break: keep-all;
  overflow-wrap: normal;
  min-width: 3.5em;
}
.md-body :deep(blockquote) {
  margin: 0 0 1em;
  padding: 2px 0 2px 12px;
  border-left: 3px solid color-mix(in srgb, var(--accent) 55%, var(--rule));
  color: var(--ink-2);
}
.md-body :deep(img) {
  max-width: 100%;
  height: auto;
  border-radius: var(--r-md);
}
.md-body :deep(hr) {
  border: 0;
  border-top: 1px solid var(--rule);
  margin: 1.4em 0;
}
</style>
