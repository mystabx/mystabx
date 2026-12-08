import fs from "node:fs";
import type { ServerResponse } from "node:http";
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

function docsRoot(repoRoot: string) {
  return path.join(repoRoot, "docs");
}

function titleFromMd(text: string, fallback: string) {
  for (const line of text.split(/\r?\n/)) {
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

/** Dev-only: serve /api/docs* from repo docs/ before proxy (portal docs browser). */
export function mystabxDocsMiddleware(repoRoot: string): Plugin {
  return {
    name: "mystabx-docs-middleware",
    configureServer(server) {
      server.middlewares.use((req, res, next) => {
        const url = req.url || "";
        if (!url.startsWith("/api/docs")) return next();
        if (req.method !== "GET" && req.method !== "HEAD") return next();

        const pathname = url.split("?", 1)[0];
        const parts = pathname.split("/").filter(Boolean); // api, docs, ...
        const root = docsRoot(repoRoot);

        if (parts.length === 2) {
          const dirs = DOC_SLUGS.map((slug) => {
            const dir = path.join(root, slug);
            let count = 0;
            try {
              count = fs
                .readdirSync(dir)
                .filter(
                  (f: string) =>
                    f.endsWith(".md") && fs.statSync(path.join(dir, f)).isFile(),
                )
                .length;
            } catch {
              count = 0;
            }
            return { slug, count };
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
          const files: { name: string; file: string; title: string }[] = [];
          try {
            for (const f of fs
              .readdirSync(dir)
              .sort((a: string, b: string) => a.localeCompare(b))) {
              if (!f.endsWith(".md")) continue;
              const full = path.join(dir, f);
              if (!fs.statSync(full).isFile()) continue;
              const text = fs.readFileSync(full, "utf8");
              const name = f.slice(0, -3);
              files.push({ name, file: f, title: titleFromMd(text, name) });
            }
          } catch {
            /* empty */
          }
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
          const full = path.resolve(path.join(root, slug, `${stem}.md`));
          const base = path.resolve(path.join(root, slug));
          if (!full.startsWith(base + path.sep) || !fs.existsSync(full)) {
            sendJson(res, 404, { ok: false, error: "not_found", slug, name: stem });
            return;
          }
          const content = fs.readFileSync(full, "utf8");
          sendJson(res, 200, {
            ok: true,
            slug,
            name: stem,
            file: `${stem}.md`,
            title: titleFromMd(content, stem),
            content,
          });
          return;
        }

        sendJson(res, 404, { ok: false, error: "not_found", path: pathname });
      });
    },
  };
}
