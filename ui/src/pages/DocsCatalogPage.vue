<script setup lang="ts">
import { computed, ref, watch } from "vue";
import { RouterLink, useRoute } from "vue-router";
import { fetchDocsList, type DocsFileMeta } from "../api/docs";
import { iaLabels } from "../components/nav/navConfig";
import { DOCS_ARTICLES } from "../data/docs-catalog.generated";
import {
  docsCategoryGroup,
  docsCategorySummary,
  excerptFromMarkdown,
} from "../data/docs-catalog-meta";

type CatalogCard = DocsFileMeta & { desc: string };

const route = useRoute();
const slug = computed(() => String(route.params.slug || route.name || ""));
const title = computed(() => iaLabels[slug.value] || slug.value);
const summary = computed(
  () =>
    docsCategorySummary[slug.value] ||
    `docs/${slug.value}/ 下的 markdown 知识条目。`,
);
const groupLabel = computed(() =>
  docsCategoryGroup[slug.value] === "learn" ? "学习 Learn" : "浏览 Browse",
);

const loading = ref(true);
const error = ref("");
const files = ref<CatalogCard[]>([]);
const query = ref("");
const sort = ref<"name" | "title">("title");

function enrich(list: DocsFileMeta[]): CatalogCard[] {
  return list.map((f) => {
    const content = DOCS_ARTICLES[slug.value]?.[f.name]?.content || "";
    return {
      ...f,
      desc: content ? excerptFromMarkdown(content) : "点击查看全文。",
    };
  });
}

const filtered = computed(() => {
  const q = query.value.trim().toLowerCase();
  let rows = files.value;
  if (q) {
    rows = rows.filter(
      (f) =>
        f.title.toLowerCase().includes(q) ||
        f.name.toLowerCase().includes(q) ||
        f.file.toLowerCase().includes(q) ||
        f.desc.toLowerCase().includes(q),
    );
  }
  const key = sort.value;
  return [...rows].sort((a, b) => a[key].localeCompare(b[key], "zh"));
});

const totalCount = computed(() => files.value.length);
const shownCount = computed(() => filtered.value.length);

async function load() {
  loading.value = true;
  error.value = "";
  query.value = "";
  const data = await fetchDocsList(slug.value);
  if (!data) {
    files.value = [];
    error.value = "无法加载目录（API 未就绪或 slug 未知）。";
  } else {
    files.value = enrich(data.files || []);
  }
  loading.value = false;
}

watch(
  slug,
  () => {
    void load();
  },
  { immediate: true },
);
</script>

<template>
  <div class="page">
    <main class="content docs-catalog">
      <header class="docs-cat-head">
        <p class="hero-kicker">{{ groupLabel }}</p>
        <div class="docs-cat-title-row">
          <h1>{{ title }}</h1>
          <span class="docs-cat-count" :aria-label="`${totalCount} 篇`">{{ totalCount }}</span>
        </div>
        <p class="docs-cat-summary">{{ summary }}</p>
      </header>

      <div class="docs-cat-toolbar" role="search">
        <label class="docs-cat-search">
          <svg
            class="icon"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="1.8"
            aria-hidden="true"
          >
            <circle cx="11" cy="11" r="7" />
            <path d="m20 20-3.5-3.5" stroke-linecap="round" />
          </svg>
          <input
            v-model="query"
            type="search"
            :placeholder="`搜索${title}…`"
            autocomplete="off"
          />
        </label>
        <label class="docs-cat-sort">
          <span class="sr-only">排序</span>
          <select v-model="sort" aria-label="排序">
            <option value="title">按标题</option>
            <option value="name">按文件名</option>
          </select>
        </label>
        <span class="docs-cat-shown" aria-live="polite">
          {{ loading ? "…" : `显示 ${shownCount} / ${totalCount}` }}
        </span>
      </div>

      <p v-if="loading" class="docs-status">加载中…</p>
      <p v-else-if="error" class="docs-status is-err">{{ error }}</p>
      <p v-else-if="!files.length" class="docs-status">该目录暂无 markdown。</p>
      <p v-else-if="!filtered.length" class="docs-status">没有匹配「{{ query }}」的条目。</p>
      <div v-else class="grid-4 docs-cat-grid" role="list">
        <RouterLink
          v-for="f in filtered"
          :key="f.name"
          class="card docs-cat-card"
          role="listitem"
          :to="{ name: 'docs-article', params: { slug, name: f.name } }"
        >
          <div class="card-name">{{ f.title }}</div>
          <p class="card-desc">{{ f.desc }}</p>
          <div class="card-foot">
            <span class="pill pill-official">本站</span>
            <span class="pill">只读</span>
            <span class="docs-cat-file">{{ f.file }}</span>
          </div>
        </RouterLink>
      </div>
    </main>
  </div>
</template>

<style scoped>
.docs-catalog {
  padding: 28px var(--gutter) 56px;
  max-width: min(1120px, 100%);
}

.docs-cat-head {
  margin-bottom: 18px;
  max-width: 52rem;
}

.docs-cat-title-row {
  display: flex;
  align-items: baseline;
  gap: 12px;
  flex-wrap: wrap;
  margin: 4px 0 10px;
}

.docs-cat-title-row h1 {
  font-family: var(--font-display);
  font-size: clamp(1.75rem, 2.8vw, 2.35rem);
  letter-spacing: -0.03em;
  margin: 0;
  line-height: 1.1;
  font-weight: 700;
}

.docs-cat-count {
  font-family: var(--font-sans);
  font-size: clamp(1.35rem, 2.2vw, 1.75rem);
  font-weight: 650;
  color: var(--muted);
  letter-spacing: -0.02em;
  line-height: 1;
}

.docs-cat-summary {
  margin: 0;
  color: var(--ink-2);
  font-size: 14.5px;
  line-height: 1.55;
  max-width: 40rem;
}

.docs-cat-toolbar {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 10px;
  margin: 0 0 18px;
  padding: 10px 0 14px;
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 85%, transparent);
}

.docs-cat-search {
  flex: 1 1 220px;
  min-width: 180px;
  max-width: 420px;
  display: flex;
  align-items: center;
  gap: 8px;
  height: 38px;
  padding: 0 12px;
  border-radius: calc(var(--r-md) + 2px);
  border: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  background: color-mix(in srgb, var(--surface) 92%, var(--sunken));
}

.docs-cat-search .icon {
  width: 16px;
  height: 16px;
  color: var(--muted);
  flex: none;
}

.docs-cat-search input {
  flex: 1;
  min-width: 0;
  border: 0;
  outline: none;
  background: transparent;
  color: var(--ink);
  font: inherit;
  font-size: 13.5px;
}

.docs-cat-search input::placeholder {
  color: var(--muted);
}

.docs-cat-sort select {
  height: 38px;
  padding: 0 28px 0 12px;
  border-radius: calc(var(--r-md) + 2px);
  border: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  background: color-mix(in srgb, var(--surface) 92%, var(--sunken));
  color: var(--ink);
  font: inherit;
  font-size: 13px;
  appearance: none;
  background-image: linear-gradient(45deg, transparent 50%, var(--muted) 50%),
    linear-gradient(135deg, var(--muted) 50%, transparent 50%);
  background-position:
    calc(100% - 14px) 16px,
    calc(100% - 9px) 16px;
  background-size:
    5px 5px,
    5px 5px;
  background-repeat: no-repeat;
}

.docs-cat-shown {
  margin-left: auto;
  color: var(--muted);
  font-size: 12.5px;
  font-family: var(--font-sans);
}

.docs-cat-grid {
  margin-top: 4px;
}

.docs-cat-card {
  text-decoration: none;
  color: inherit;
}

.docs-cat-card:focus-visible {
  outline: 2px solid color-mix(in srgb, var(--accent) 70%, transparent);
  outline-offset: 2px;
}

.docs-cat-file {
  margin-left: auto;
  font-family: var(--font-code);
  font-size: 11.5px;
  color: var(--muted);
}

.docs-status {
  color: var(--muted);
  font-size: 14px;
  margin: 8px 0 0;
}

.docs-status.is-err {
  color: var(--danger, #b42318);
}

.sr-only {
  position: absolute;
  width: 1px;
  height: 1px;
  padding: 0;
  margin: -1px;
  overflow: hidden;
  clip: rect(0, 0, 0, 0);
  white-space: nowrap;
  border: 0;
}

@media (width <= 640px) {
  .docs-cat-shown {
    margin-left: 0;
    width: 100%;
  }
}
</style>
