<script setup lang="ts">
import { computed, nextTick, ref, watch } from "vue";
import { RouterLink, useRoute, useRouter } from "vue-router";
import { fetchDocsArticle } from "../../../api/docs";
import { iaLabels } from "../../../components/nav/navConfig";
import { useChromeGlass } from "../../../composables/useChromeGlass";
import {
  docAccessLabel,
  resolveDocAccess,
  stripDocFrontmatter,
  type DocAccess,
} from "../../../data/docs-catalog-meta";
import {
  DOC_SECTION_QUERY,
  renderMarkdown,
} from "../../../lib/renderMarkdown";

const route = useRoute();
const router = useRouter();
const { chromeGlass } = useChromeGlass();
const slug = computed(() => String(route.params.slug || ""));
const name = computed(() => String(route.params.name || ""));
const section = computed(() => iaLabels[slug.value] || slug.value);

const loading = ref(true);
const error = ref("");
const title = ref("");
const html = ref("");
const accessTier = ref<DocAccess>("all");
const accessLabel = computed(() => docAccessLabel(accessTier.value));
const articleEl = ref<HTMLElement | null>(null);

/** Root-aliased articles keep relative links as if written under docs/. */
const ROOT_ALIAS_BASE: Record<string, string> = {
  "topics/product-design": "/docs",
  "topics/changelog": "/docs",
  "topics/versioning": "/docs",
};

function articleBasePath(): string {
  const key = `${slug.value}/${name.value}`;
  return ROOT_ALIAS_BASE[key] || `/docs/${slug.value}`;
}

async function load() {
  loading.value = true;
  error.value = "";
  html.value = "";
  accessTier.value = "all";
  const data = await fetchDocsArticle(slug.value, name.value);
  if (!data) {
    title.value = name.value;
    error.value = "文档不存在或 API 未就绪。";
  } else {
    title.value = data.title || data.name;
    accessTier.value = resolveDocAccess(slug.value, name.value, data.access);
    html.value = renderMarkdown(stripDocFrontmatter(data.content || ""), {
      basePath: articleBasePath(),
      articlePath: `/${slug.value}/${name.value}`,
    });
  }
  loading.value = false;
  await nextTick();
  scrollToSection(sectionQuery());
}

function sectionQuery(): string {
  const raw = route.query[DOC_SECTION_QUERY];
  const v = Array.isArray(raw) ? raw[0] : raw;
  return v ? String(v) : "";
}

function scrollToSection(sectionId: string) {
  if (!sectionId || !articleEl.value) return;
  const root = articleEl.value;
  const escaped = CSS.escape(sectionId);
  const el =
    root.querySelector(`#${escaped}`) ||
    root.querySelector(`[id^="${escaped}-"]`) ||
    Array.from(root.querySelectorAll("h1,h2,h3,h4")).find((node) => {
      const id = node.id || "";
      const text = (node.textContent || "").trim();
      return (
        id === sectionId ||
        id.startsWith(`${sectionId}-`) ||
        text.startsWith(sectionId)
      );
    });
  if (el && "scrollIntoView" in el) {
    (el as HTMLElement).scrollIntoView({ behavior: "smooth", block: "start" });
  }
}

function onArticleClick(ev: MouseEvent) {
  const target = ev.target;
  if (!(target instanceof Element)) return;
  const a = target.closest("a");
  if (!a || !articleEl.value?.contains(a)) return;

  const href = a.getAttribute("href") || "";
  if (!href || a.target === "_blank") return;

  // Portal hash route: #/guides/foo?s=12.7
  if (href.startsWith("#/")) {
    ev.preventDefault();
    const [pathAndQuery] = href.slice(1).split("#");
    const qIdx = pathAndQuery.indexOf("?");
    const path = qIdx >= 0 ? pathAndQuery.slice(0, qIdx) : pathAndQuery;
    const qs = qIdx >= 0 ? pathAndQuery.slice(qIdx + 1) : "";
    const query: Record<string, string> = {};
    if (qs) {
      for (const part of qs.split("&")) {
        const [k, v = ""] = part.split("=");
        if (k) query[decodeURIComponent(k)] = decodeURIComponent(v);
      }
    }
    void router.push({ path, query });
    return;
  }

  // Same-article section: ?s=12.7
  if (href.startsWith(`?${DOC_SECTION_QUERY}=`) || href.startsWith("?s=")) {
    ev.preventDefault();
    const params = new URLSearchParams(href.slice(1));
    const s = params.get(DOC_SECTION_QUERY) || params.get("s") || "";
    void router.replace({
      path: route.path,
      query: s ? { ...route.query, [DOC_SECTION_QUERY]: s } : route.query,
    });
    nextTick(() => scrollToSection(s));
  }
}

watch([slug, name], () => {
  void load();
}, { immediate: true });

watch(
  () => route.query[DOC_SECTION_QUERY],
  () => {
    if (!loading.value) nextTick(() => scrollToSection(sectionQuery()));
  },
);
</script>

<template>
  <div class="page">
    <main class="content docs-article">
      <nav
        class="docs-crumb"
        :class="{ 'is-stuck': chromeGlass }"
        aria-label="面包屑"
      >
        <RouterLink :to="{ name: slug }">{{ section }}</RouterLink>
        <span aria-hidden="true">/</span>
        <span>{{ title || name }}</span>
      </nav>

      <p v-if="loading" class="docs-status">加载中…</p>
      <template v-else-if="error">
        <h1>{{ title || name }}</h1>
        <p class="docs-status is-err">{{ error }}</p>
      </template>
      <template v-else>
        <header class="docs-article-head">
          <h1 class="docs-article-title">{{ title || name }}</h1>
          <div class="docs-article-meta" aria-label="文档元信息">
            <span
              class="pill pill-access"
              :class="`pill-access-${accessTier}`"
              :title="`开放范围：${accessLabel}`"
            >{{ accessLabel }}</span>
          </div>
        </header>
        <article
          ref="articleEl"
          class="md-body docs-article-body"
          v-html="html"
          @click="onArticleClick"
        />
      </template>
    </main>
  </div>
</template>

<style scoped>
.docs-article {
  /* Crumb sticks under TopBar; headings offset for hash / ?s= scroll */
  --docs-crumb-offset: calc(var(--head-h) + 56px);
  padding: 24px var(--gutter) 56px;
  max-width: 780px;
}
.docs-crumb {
  position: sticky;
  top: var(--head-h);
  z-index: 20;
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  align-items: center;
  font-size: 13px;
  color: var(--muted);
  /* Bleed to column edges; extra bottom padding so text isn’t cramped vs article */
  margin: -4px calc(-1 * var(--gutter)) 8px;
  padding: 14px var(--gutter) 20px;
  /* At rest: no discrete bar — sit on page paper */
  background: transparent;
  box-shadow: none;
  transition:
    background var(--motion-med, 180ms) var(--ease, ease),
    box-shadow var(--motion-med, 180ms) var(--ease, ease),
    backdrop-filter var(--motion-med, 180ms) var(--ease, ease),
    -webkit-backdrop-filter var(--motion-med, 180ms) var(--ease, ease);
}
/* Soft veil only while stuck under TopBar (same scroll cue as chrome glass) */
.docs-crumb.is-stuck {
  background: linear-gradient(
    180deg,
    color-mix(in srgb, var(--paper-3, var(--paper)) 94%, transparent) 0%,
    color-mix(in srgb, var(--paper) 72%, transparent) 58%,
    color-mix(in srgb, var(--paper) 0%, transparent) 100%
  );
  -webkit-backdrop-filter: saturate(1.2) blur(10px);
  backdrop-filter: saturate(1.2) blur(10px);
  box-shadow: 0 1px 0 color-mix(in srgb, var(--rule) 28%, transparent);
}
.docs-crumb a {
  color: var(--accent);
  font-weight: 600;
  text-decoration: underline;
  text-decoration-color: transparent;
  text-underline-offset: 3px;
  transition:
    color var(--motion-med, 180ms) var(--ease, ease),
    text-decoration-color var(--motion-med, 180ms) var(--ease, ease);
}
.docs-crumb a:hover {
  text-decoration-color: color-mix(in srgb, var(--accent) 70%, transparent);
}
.docs-status {
  color: var(--muted);
  font-size: 14px;
}
.docs-status.is-err {
  color: var(--danger, #b42318);
}
.docs-article-head {
  margin: 0 0 14px;
}
.docs-article-title {
  font-family: var(--font-display);
  font-size: clamp(1.55rem, 2.3vw, 1.95rem);
  letter-spacing: -0.02em;
  margin: 0;
  line-height: 1.2;
  font-weight: 700;
  scroll-margin-top: var(--docs-crumb-offset);
}
/* Meta row mirrors catalog card footer pills (本站 / 只读 / access). */
.docs-article-meta {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px;
  margin-top: 10px;
}
/* Title lives in the header; hide duplicate markdown H1. */
.docs-article-body :deep(> h1:first-child) {
  display: none;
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
.md-body :deep(h1),
.md-body :deep(h2),
.md-body :deep(h3),
.md-body :deep(h4) {
  scroll-margin-top: var(--docs-crumb-offset);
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
  text-decoration-thickness: 1px;
  text-underline-offset: 3px;
  text-decoration-color: color-mix(in srgb, var(--accent) 45%, transparent);
  transition:
    color var(--motion-med, 180ms) var(--ease, ease),
    text-decoration-color var(--motion-med, 180ms) var(--ease, ease),
    text-underline-offset var(--motion-fast, 120ms) var(--ease, ease);
}
.md-body :deep(a:hover) {
  text-decoration-color: var(--accent);
  text-underline-offset: 4px;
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
