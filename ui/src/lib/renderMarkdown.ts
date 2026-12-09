import { marked } from "marked";

marked.setOptions({
  gfm: true,
  breaks: false,
});

const DOC_SLUGS = new Set([
  "brokers",
  "marketdata",
  "trading",
  "risk",
  "backtest",
  "guides",
  "examples",
  "commands",
  "config",
  "api",
  "topics",
  "learn",
  "playbook",
]);

/**
 * Root-level docs/*.md that are not under a sidebar slug, mapped to a portal
 * article route (served via API root aliases).
 */
const ROOT_MD_ROUTE: Record<string, { slug: string; name: string }> = {
  "product-design": { slug: "topics", name: "product-design" },
  architecture: { slug: "playbook", name: "architecture" },
  changelog: { slug: "topics", name: "changelog" },
  versioning: { slug: "topics", name: "versioning" },
};

/** Query key for in-article section targets (hash-router cannot use #fragment). */
export const DOC_SECTION_QUERY = "s";

export type RenderMarkdownOptions = {
  /**
   * Absolute site path of the article directory, e.g. `/docs/playbook`.
   * Relative img/href targets in the markdown are resolved against this
   * and rewritten to portal hash routes or root-absolute `/docs/...` assets.
   */
  basePath?: string;
  /**
   * Current portal article path without hash, e.g. `/guides/frontend-components`.
   * Used so same-page § anchors become `#/guides/…?s=12.7` (hash-router safe).
   */
  articlePath?: string;
};

/** Escape then allow a conservative subset via marked → strip scripts. */
export function renderMarkdown(
  src: string,
  options: RenderMarkdownOptions = {},
): string {
  const basePath = options.basePath || "";
  const articlePath = options.articlePath || "";
  const renderer = new marked.Renderer();

  renderer.heading = function heading({ tokens, depth }) {
    const text = this.parser.parseInline(tokens);
    const id = headingId(stripTags(text));
    return `<h${depth} id="${escapeAttr(id)}">${text}</h${depth}>\n`;
  };

  renderer.link = function link({ href, title, tokens }) {
    const text = this.parser.parseInline(tokens);
    const resolved = resolveDocHref(
      href || "",
      basePath,
      stripTags(text),
      articlePath,
    );
    if (!resolved.href) return text;
    let out = `<a href="${escapeAttr(resolved.href)}"`;
    if (title) out += ` title="${escapeAttr(title)}"`;
    if (resolved.external) {
      out += ` target="_blank" rel="noopener noreferrer"`;
    }
    if (resolved.docLink) out += ` data-doc-link="1"`;
    out += `>${text}</a>`;
    return out;
  };

  const html = marked.parse(src || "", { async: false, renderer }) as string;
  const rewritten = basePath ? rewriteRelativeUrls(html, basePath) : html;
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
    if (seg.includes("\0") || seg.includes("\\")) return raw;
    out.push(seg);
  }
  // Only rewrite targets that stay under docs/
  if (out[0] !== "docs") return raw;
  return `/${out.join("/")}`;
}

/**
 * Map a markdown href to a portal hash route, asset URL, or external URL.
 * Section targets use `?s=` because createWebHashHistory cannot nest `#fragment`.
 */
export function resolveDocHref(
  href: string,
  basePath: string,
  linkText = "",
  articlePath = "",
): { href: string; external: boolean; docLink: boolean } {
  const raw = (href || "").trim();
  if (!raw || /^javascript:/i.test(raw)) {
    return { href: "", external: false, docLink: false };
  }

  if (/^(?:[a-z][a-z0-9+.-]*:|\/\/)/i.test(raw)) {
    return { href: raw, external: true, docLink: false };
  }

  // Same-page section: #12.7 or #10-侧栏…
  if (raw.startsWith("#")) {
    const section = sectionFromHashOrText(raw.slice(1), linkText);
    if (!section) return { href: raw, external: false, docLink: false };
    const path = articlePath.startsWith("/") ? articlePath : "";
    const hrefOut = path
      ? `#${path}?${DOC_SECTION_QUERY}=${encodeURIComponent(section)}`
      : `?${DOC_SECTION_QUERY}=${encodeURIComponent(section)}`;
    return { href: hrefOut, external: false, docLink: true };
  }

  const [pathPart, hashPart = ""] = splitHref(raw);
  let abs = pathPart;
  if (!pathPart.startsWith("/")) {
    abs = resolveDocUrl(pathPart, basePath);
  }

  // Repo paths outside docs/ (e.g. ../../ui/src/...) → GitHub
  if (!abs.startsWith("/docs/") && !pathPart.startsWith("/")) {
    const repoFile = repoPathFromRelative(pathPart, basePath);
    if (repoFile) {
      return {
        href: `https://github.com/mystabx/mystabx/blob/main/${repoFile}`,
        external: true,
        docLink: false,
      };
    }
  }

  if (abs.startsWith("/docs/") && /\.md$/i.test(abs.split("?")[0])) {
    const route = portalRouteForDocsFile(abs.split("?")[0]);
    if (route) {
      const section = sectionFromHashOrText(hashPart, linkText);
      let next = `#/${route.slug}/${route.name}`;
      if (section) next += `?${DOC_SECTION_QUERY}=${encodeURIComponent(section)}`;
      return { href: next, external: false, docLink: true };
    }
  }

  // Assets / other absolute docs paths stay as-is (img already handled separately)
  if (abs.startsWith("/")) {
    return { href: abs, external: false, docLink: false };
  }

  return { href: raw, external: false, docLink: false };
}

/** Stable heading id: prefer leading section numbers (`12.7`). */
export function headingId(text: string): string {
  const plain = (text || "").trim();
  const num = plain.match(/^(\d+(?:\.\d+)*)\b/);
  if (num) return num[1];
  return slugifyHeading(plain);
}

/** Pick section id from explicit hash and/or `§12.7` in link text. */
export function sectionFromHashOrText(hash: string, linkText: string): string {
  const h = decodeURIComponent((hash || "").replace(/^#/, "").trim());
  if (h) {
    const num = h.match(/^(\d+(?:\.\d+)*)/);
    if (num) return num[1];
    return slugifyHeading(h);
  }
  const fromText = (linkText || "").match(/§\s*(\d+(?:\.\d+)*)/);
  return fromText ? fromText[1] : "";
}

export function portalRouteForDocsFile(
  absPath: string,
): { slug: string; name: string } | null {
  const rel = absPath.replace(/^\/docs\//, "");
  const parts = rel.split("/").filter(Boolean);
  if (parts.length === 1 && /\.md$/i.test(parts[0])) {
    const stem = parts[0].replace(/\.md$/i, "");
    return ROOT_MD_ROUTE[stem] || null;
  }
  if (parts.length === 2 && /\.md$/i.test(parts[1])) {
    const slug = parts[0];
    const name = parts[1].replace(/\.md$/i, "");
    if (DOC_SLUGS.has(slug) && name) return { slug, name };
  }
  return null;
}

function rewriteRelativeUrls(html: string, basePath: string): string {
  // Images (and any leftover relative href/src) — links are handled in renderer.
  return html.replace(
    /\b(src|href)="([^"]*)"/gi,
    (m, attr: string, value: string) => {
      if (attr.toLowerCase() === "href") {
        // Already rewritten to #/…, ?s=, http(s), or /docs/…
        if (/^(?:#\/|\?|#|\/|https?:|mailto:)/i.test(value)) return m;
      }
      const next = resolveDocUrl(value, basePath);
      return `${attr}="${next}"`;
    },
  );
}

function splitHref(href: string): [string, string] {
  const i = href.indexOf("#");
  if (i < 0) return [href, ""];
  return [href.slice(0, i), href.slice(i + 1)];
}

function repoPathFromRelative(rel: string, basePath: string): string | null {
  const baseParts = basePath.split("/").filter(Boolean); // ['docs','guides']
  const out = [...baseParts];
  for (const seg of rel.split("/")) {
    if (!seg || seg === ".") continue;
    if (seg === "..") {
      if (out.length) out.pop();
      continue;
    }
    if (seg.includes("\0") || seg.includes("\\")) return null;
    out.push(seg);
  }
  if (out[0] === "docs") return null;
  // Walked above docs/ → paths like ui/src/... or AGENTS.md
  return out.join("/");
}

function slugifyHeading(text: string): string {
  return text
    .trim()
    .toLowerCase()
    .replace(/[^\p{L}\p{N}\s._-]+/gu, "")
    .replace(/\s+/g, "-")
    .replace(/-+/g, "-")
    .replace(/^-|-$/g, "")
    .slice(0, 120) || "section";
}

function stripTags(s: string): string {
  return s.replace(/<[^>]*>/g, "");
}

function escapeAttr(s: string): string {
  return s
    .replace(/&/g, "&amp;")
    .replace(/"/g, "&quot;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;");
}

function sanitizeHtml(html: string): string {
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
