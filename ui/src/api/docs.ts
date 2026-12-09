/** Portal knowledge docs — GET /api/docs* with generated fallback. */

import {
  DOCS_ARTICLES,
  DOCS_DIR_COUNTS,
  type GeneratedDocFile,
} from "../data/docs-catalog.generated";

export type DocsDirCount = {
  slug: string;
  count: number;
};

export type DocsFileMeta = {
  name: string;
  file: string;
  title: string;
  /** Open scope: all | lite | pro | ultra */
  access?: string;
};

export type DocsListResponse = {
  ok: boolean;
  slug: string;
  files: DocsFileMeta[];
  count: number;
};

export type DocsArticleResponse = {
  ok: boolean;
  slug: string;
  name: string;
  file: string;
  title: string;
  access?: string;
  content: string;
};

function fallbackList(slug: string): DocsListResponse {
  const arts = DOCS_ARTICLES[slug] || {};
  const files: DocsFileMeta[] = Object.values(arts).map((a: GeneratedDocFile) => ({
    name: a.name,
    file: a.file,
    title: a.title,
    access: a.access || "all",
  }));
  files.sort((a, b) => a.name.localeCompare(b.name));
  return { ok: true, slug, files, count: files.length };
}

function fallbackArticle(slug: string, name: string): DocsArticleResponse | null {
  const stem = name.endsWith(".md") ? name.slice(0, -3) : name;
  const a = DOCS_ARTICLES[slug]?.[stem];
  if (!a) return null;
  return {
    ok: true,
    slug,
    name: a.name,
    file: a.file,
    title: a.title,
    access: a.access || "all",
    content: a.content,
  };
}

export async function fetchDocsCounts(): Promise<DocsDirCount[]> {
  try {
    const res = await fetch("/api/docs");
    const body = (await res.json()) as { ok?: boolean; dirs?: DocsDirCount[] };
    if (res.ok && Array.isArray(body.dirs) && body.dirs.length) return body.dirs;
  } catch {
    /* fallback */
  }
  return DOCS_DIR_COUNTS;
}

export async function fetchDocsList(slug: string): Promise<DocsListResponse | null> {
  try {
    const res = await fetch(`/api/docs/${encodeURIComponent(slug)}`);
    const body = (await res.json()) as DocsListResponse;
    if (res.ok && body?.ok) return body;
  } catch {
    /* fallback */
  }
  return fallbackList(slug);
}

export async function fetchDocsArticle(
  slug: string,
  name: string,
): Promise<DocsArticleResponse | null> {
  try {
    const res = await fetch(
      `/api/docs/${encodeURIComponent(slug)}/${encodeURIComponent(name)}`,
    );
    const body = (await res.json()) as DocsArticleResponse;
    if (res.ok && body?.ok) return body;
  } catch {
    /* fallback */
  }
  return fallbackArticle(slug, name);
}
