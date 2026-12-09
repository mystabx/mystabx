import { spawnSync } from "node:child_process";
import type { IncomingMessage, ServerResponse } from "node:http";
import path from "node:path";
import type { Plugin } from "vite";

const SECTIONS: Record<string, string> = {
  "/api/settings/catalog": "catalog",
  "/api/settings/environments": "environments",
  "/api/settings/data-sources": "data-sources",
};

function sendJson(res: ServerResponse, status: number, body: string) {
  const payload = body.endsWith("\n") ? body : `${body}\n`;
  res.statusCode = status;
  res.setHeader("Content-Type", "application/json; charset=utf-8");
  res.setHeader("Cache-Control", "no-store");
  res.setHeader("Content-Length", Buffer.byteLength(payload));
  res.end(payload);
}

function runCatalog(repoRoot: string, which: string): { status: number; body: string } {
  const py = process.env.MYSTABX_PYTHON || "python3";
  const script = path.join(repoRoot, "api", "settings_catalog.py");
  const run = spawnSync(py, [script, which], {
    cwd: repoRoot,
    encoding: "utf8",
    timeout: 8000,
    maxBuffer: 1024 * 1024,
  });
  const body = (run.stdout || "").trim();
  if (run.error || run.status !== 0 || !body) {
    return {
      status: 500,
      body: JSON.stringify({
        ok: false,
        code: "settings_catalog_failed",
        message: "settings catalog failed",
      }),
    };
  }
  return { status: 200, body };
}

/** Dev-only: serve /api/settings/* from api/settings_catalog.py before the 8080 proxy. */
export function mystabxSettingsMiddleware(repoRoot: string): Plugin {
  return {
    name: "mystabx-settings-middleware",
    configureServer(server) {
      server.middlewares.use((req: IncomingMessage, res: ServerResponse, next: () => void) => {
        const pathname = (req.url || "").split("?", 1)[0];
        const which = SECTIONS[pathname];
        if (!which) return next();
        if (req.method !== "GET" && req.method !== "HEAD") return next();
        const result = runCatalog(repoRoot, which);
        if (req.method === "HEAD") {
          res.statusCode = result.status;
          res.setHeader("Content-Type", "application/json; charset=utf-8");
          res.setHeader("Cache-Control", "no-store");
          res.end();
          return;
        }
        sendJson(res, result.status, result.body);
      });
    },
  };
}
