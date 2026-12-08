import { marked } from "marked";

marked.setOptions({
  gfm: true,
  breaks: false,
});

/** Escape then allow a conservative subset via marked → strip scripts. */
export function renderMarkdown(src: string): string {
  const html = marked.parse(src || "", { async: false }) as string;
  return sanitizeHtml(html);
}

function sanitizeHtml(html: string): string {
  // Strip script/style/iframe and on* handlers; keep common markdown tags.
  return html
    .replace(/<\/(?:script|style|iframe|object|embed)[^>]*>/gi, "")
    .replace(/<(?:script|style|iframe|object|embed)[^>]*>[\s\S]*?<\/(?:script|style|iframe|object|embed)>/gi, "")
    .replace(/<(?:script|style|iframe|object|embed)[^>]*\/?>/gi, "")
    .replace(/\son[a-z]+\s*=\s*(["']).*?\1/gi, "")
    .replace(/\son[a-z]+\s*=\s*[^\s>]+/gi, "")
    .replace(/javascript:/gi, "");
}
