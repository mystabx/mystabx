import fs from "node:fs";
import type { IncomingMessage, ServerResponse } from "node:http";
import path from "node:path";
import type { Plugin } from "vite";

const DOC_SLUGS = [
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
] as const;

const slugSet = new Set<string>(DOC_SLUGS);

/** Root docs/*.md exposed under a portal slug (same as api/docs_lib.py). */
const ROOT_DOC_ALIASES: Record<string, Record<string, string>> = {
  topics: {
    "product-design": "product-design.md",
    changelog: "changelog.md",
    versioning: "versioning.md",
  },
};

const STATIC_MIME: Record<string, string> = {
  ".svg": "image/svg+xml; charset=utf-8",
  ".png": "image/png",
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".gif": "image/gif",
  ".webp": "image/webp",
  ".ico": "image/x-icon",
};

function docsRoot(repoRoot: string) {
  return path.join(repoRoot, "docs");
}

const ACCESS_VALUES = new Set(["all", "lite", "pro", "ultra"]);

function parseFrontmatter(text: string): {
  meta: Record<string, string>;
  body: string;
} {
  const src = text.replace(/^\uFEFF/, "");
  if (!src.startsWith("---")) return { meta: {}, body: text };
  const lines = src.split(/\r?\n/);
  if (lines[0].trim() !== "---") return { meta: {}, body: text };
  const meta: Record<string, string> = {};
  for (let i = 1; i < lines.length; i++) {
    const line = lines[i];
    if (line.trim() === "---") {
      return { meta, body: lines.slice(i + 1).join("\n").replace(/^\n/, "") };
    }
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith("#") || !trimmed.includes(":")) continue;
    const idx = trimmed.indexOf(":");
    const key = trimmed.slice(0, idx).trim().toLowerCase();
    const val = trimmed.slice(idx + 1).trim().replace(/^["']|["']$/g, "");
    meta[key] = val;
  }
  return { meta: {}, body: text };
}

function accessFromMd(text: string): string {
  const { meta } = parseFrontmatter(text);
  const raw = (meta.access || "").trim().toLowerCase();
  return ACCESS_VALUES.has(raw) ? raw : "all";
}

function titleFromMd(text: string, fallback: string) {
  const { body } = parseFrontmatter(text);
  for (const line of body.split(/\r?\n/)) {
    const s = line.trim();
    if (s.startsWith("# ")) return s.slice(2).trim() || fallback;
  }
  return fallback;
}

function sendJson(res: ServerResponse, code: number, body: unknown) {
  const data = Buffer.from(JSON.stringify(body), "utf8");
  res.statusCode = code;
  res.setHeader("Content-Type", "application/json; charset=utf-8");
  res.setHeader("Cache-Control", "no-store");
  res.setHeader("Content-Length", String(data.length));
  res.end(data);
}

function safeStem(name: string): string | null {
  let raw = name.trim();
  if (raw.endsWith(".md")) raw = raw.slice(0, -3);
  if (!/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(raw)) return null;
  if (raw.includes("..") || raw.includes("/") || raw.includes("\\")) return null;
  return raw;
}

/** Only allow image-like assets under docs/ (containment-checked). */
function tryServeDocsStatic(
  req: IncomingMessage,
  res: ServerResponse,
  repoRoot: string,
  pathname: string,
): boolean {
  if (!pathname.startsWith("/docs/")) return false;
  if (req.method !== "GET" && req.method !== "HEAD") return false;

  const rel = decodeURIComponent(pathname.slice("/docs/".length));
  if (!rel || rel.includes("\0") || path.isAbsolute(rel)) {
    res.statusCode = 400;
    res.end();
    return true;
  }
  const segments = rel.split("/").filter(Boolean);
  if (!segments.length || segments.some((s) => s === ".." || s === ".")) {
    res.statusCode = 400;
    res.end();
    return true;
  }

  const ext = path.extname(segments[segments.length - 1] || "").toLowerCase();
  const mime = STATIC_MIME[ext];
  if (!mime) return false;

  const root = path.resolve(docsRoot(repoRoot));
  const full = path.resolve(path.join(root, ...segments));
  if (full !== root && !full.startsWith(root + path.sep)) {
    res.statusCode = 403;
    res.end();
    return true;
  }
  if (!fs.existsSync(full) || !fs.statSync(full).isFile()) {
    res.statusCode = 404;
    res.end("not found");
    return true;
  }

  const body = fs.readFileSync(full);
  res.statusCode = 200;
  res.setHeader("Content-Type", mime);
  res.setHeader("Cache-Control", "no-cache");
  res.setHeader("Content-Length", String(body.length));
  if (req.method === "HEAD") {
    res.end();
  } else {
    res.end(body);
  }
  return true;
}

/** Dev-only: serve /api/docs* + /docs/* assets from repo docs/ before proxy. */
export function mystabxDocsMiddleware(repoRoot: string): Plugin {
  return {
    name: "mystabx-docs-middleware",
    configureServer(server) {
      server.middlewares.use((req, res, next) => {
        const url = req.url || "";
        const pathname = url.split("?", 1)[0];

        if (tryServeDocsStatic(req, res, repoRoot, pathname)) return;

        if (!url.startsWith("/api/docs")) return next();
        if (req.method !== "GET" && req.method !== "HEAD") return next();

        const parts = pathname.split("/").filter(Boolean); // api, docs, ...
        const root = docsRoot(repoRoot);

        if (parts.length === 2) {
          const dirs = DOC_SLUGS.map((slug) => {
            const dir = path.join(root, slug);
            const names = new Set<string>();
            try {
              for (const f of fs.readdirSync(dir)) {
                if (
                  f.endsWith(".md") &&
                  fs.statSync(path.join(dir, f)).isFile()
                ) {
                  names.add(f.slice(0, -3));
                }
              }
            } catch {
              /* empty */
            }
            const aliases = ROOT_DOC_ALIASES[slug] || {};
            for (const [stem, file] of Object.entries(aliases)) {
              if (fs.existsSync(path.join(root, file))) names.add(stem);
            }
            return { slug, count: names.size };
          });
          sendJson(res, 200, { ok: true, dirs });
          return;
        }

        if (parts.length === 3) {
          const slug = parts[2];
          if (!slugSet.has(slug)) {
            sendJson(res, 404, { ok: false, error: "unknown_slug", slug });
            return;
          }
          const dir = path.join(root, slug);
          const files: {
            name: string;
            file: string;
            title: string;
            access: string;
          }[] = [];
          const seen = new Set<string>();
          try {
            for (const f of fs
              .readdirSync(dir)
              .sort((a: string, b: string) => a.localeCompare(b))) {
              if (!f.endsWith(".md")) continue;
              const full = path.join(dir, f);
              if (!fs.statSync(full).isFile()) continue;
              const text = fs.readFileSync(full, "utf8");
              const name = f.slice(0, -3);
              seen.add(name);
              files.push({
                name,
                file: f,
                title: titleFromMd(text, name),
                access: accessFromMd(text),
              });
            }
          } catch {
            /* empty */
          }
          const aliases = ROOT_DOC_ALIASES[slug] || {};
          for (const [stem, file] of Object.entries(aliases)) {
            if (seen.has(stem)) continue;
            const full = path.join(root, file);
            if (!fs.existsSync(full) || !fs.statSync(full).isFile()) continue;
            const text = fs.readFileSync(full, "utf8");
            files.push({
              name: stem,
              file,
              title: titleFromMd(text, stem),
              access: accessFromMd(text),
            });
          }
          files.sort((a, b) => a.name.localeCompare(b.name));
          sendJson(res, 200, { ok: true, slug, files, count: files.length });
          return;
        }

        if (parts.length === 4) {
          const slug = parts[2];
          const stem = safeStem(decodeURIComponent(parts[3]));
          if (!slugSet.has(slug) || !stem) {
            sendJson(res, 404, { ok: false, error: "not_found", slug, name: parts[3] });
            return;
          }
          const aliasFile = ROOT_DOC_ALIASES[slug]?.[stem];
          let full: string;
          if (aliasFile) {
            full = path.resolve(path.join(root, aliasFile));
            const base = path.resolve(root);
            if (!full.startsWith(base + path.sep) || !fs.existsSync(full)) {
              sendJson(res, 404, { ok: false, error: "not_found", slug, name: stem });
              return;
            }
          } else {
            full = path.resolve(path.join(root, slug, `${stem}.md`));
            const base = path.resolve(path.join(root, slug));
            if (!full.startsWith(base + path.sep) || !fs.existsSync(full)) {
              sendJson(res, 404, { ok: false, error: "not_found", slug, name: stem });
              return;
            }
          }
          const content = fs.readFileSync(full, "utf8");
          sendJson(res, 200, {
            ok: true,
            slug,
            name: stem,
            file: aliasFile || `${stem}.md`,
            title: titleFromMd(content, stem),
            access: accessFromMd(content),
            content,
          });
          return;
        }

        sendJson(res, 404, { ok: false, error: "not_found", path: pathname });
      });
    },
  };
}
