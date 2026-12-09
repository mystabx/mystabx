import { marked } from "marked";

marked.setOptions({
  gfm: true,
  breaks: false,
});

export type RenderMarkdownOptions = {
  /**
   * Absolute site path of the article directory, e.g. `/docs/playbook`.
   * Relative img/href targets in the markdown are resolved against this
   * and rewritten to root-absolute `/docs/...` URLs so hash-router pages
   * still fetch the correct Vite / API static asset.
   */
  basePath?: string;
};

/** Escape then allow a conservative subset via marked → strip scripts. */
export function renderMarkdown(
  src: string,
  options: RenderMarkdownOptions = {},
): string {
  const html = marked.parse(src || "", { async: false }) as string;
  const rewritten = options.basePath
    ? rewriteRelativeUrls(html, options.basePath)
    : html;
  return sanitizeHtml(rewritten);
}

/** Resolve `../assets/foo.svg` against `/docs/playbook` → `/docs/assets/foo.svg`. */
export function resolveDocUrl(url: string, basePath: string): string {
  const raw = (url || "").trim();
  if (!raw) return raw;
  if (/^(?:[a-z][a-z0-9+.-]*:|\/\/|#|\/)/i.test(raw)) return raw;

  const baseParts = basePath.split("/").filter(Boolean);
  const out = [...baseParts];
  for (const seg of raw.split("/")) {
    if (!seg || seg === ".") continue;
    if (seg === "..") {
      if (out.length) out.pop();
      continue;
    }
    if (seg.includes("\0") || seg === ".." || seg.includes("\\")) return raw;
    out.push(seg);
  }
  // Only rewrite targets that stay under docs/
  if (out[0] !== "docs") return raw;
  return `/${out.join("/")}`;
}

function rewriteRelativeUrls(html: string, basePath: string): string {
  return html.replace(
    /\b(src|href)="([^"]*)"/gi,
    (_m, attr: string, value: string) => {
      const next = resolveDocUrl(value, basePath);
      return `${attr}="${next}"`;
    },
  );
}

function sanitizeHtml(html: string): string {
  // Strip script/style/iframe and on* handlers; keep common markdown tags.
  return html
    .replace(/<\/(?:script|style|iframe|object|embed)[^>]*>/gi, "")
    .replace(
      /<(?:script|style|iframe|object|embed)[^>]*>[\s\S]*?<\/(?:script|style|iframe|object|embed)>/gi,
      "",
    )
    .replace(/<(?:script|style|iframe|object|embed)[^>]*\/?>/gi, "")
    .replace(/\son[a-z]+\s*=\s*(["']).*?\1/gi, "")
    .replace(/\son[a-z]+\s*=\s*[^\s>]+/gi, "")
    .replace(/javascript:/gi, "");
}
