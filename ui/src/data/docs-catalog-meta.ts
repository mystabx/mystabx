/** Portal category page copy — title lives in navConfig; summary here. */

/** Document open scope (membership importance). Frontmatter `access:` overrides this map. */
export type DocAccess = "all" | "lite" | "pro" | "ultra";

export const DOC_ACCESS_LABEL: Record<DocAccess, string> = {
  all: "全部用户",
  lite: "Lite",
  pro: "Pro",
  ultra: "Ultra",
};

/**
 * Initial classification by document importance (v0.6.62).
 * Prefer YAML frontmatter `access:` on the markdown; this map is the FE fallback
 * when API/generated omit the field (e.g. older builds).
 *
 * Heuristic:
 * - all: onboarding / ops manual / overview
 * - lite: early guides users need soon
 * - pro: deeper engineering
 * - ultra: advanced architecture / backend standards
 */
export const DOC_ACCESS: Record<string, DocAccess> = {
  "guides/local-start": "all",
  "guides/ops-manual-sync": "lite",
  "guides/lightweight-charts": "lite",
  "guides/frontend-components": "pro",
  "guides/history-data-read": "pro",
  "guides/multitask-commit-safety": "pro",
  "guides/backend-standards": "ultra",
  "learn/operations-manual": "all",
  "learn/overview": "all",
  "playbook/overview": "all",
  "playbook/architecture": "lite",
  "marketdata/lightweight-charts": "lite",
  "marketdata/history-data-read": "pro",
  "marketdata/ctp-md-ws": "lite",
  "marketdata/ctp-md-sse": "lite",
  "brokers/ctp-hongyuan": "lite",
  "topics/changelog": "all",
  "topics/versioning": "lite",
  "topics/product-design": "pro",
  "topics/overview": "all",
};

export function normalizeDocAccess(raw: unknown): DocAccess | null {
  const v = String(raw || "")
    .trim()
    .toLowerCase();
  if (v === "all" || v === "全部" || v === "全部用户") return "all";
  if (v === "lite") return "lite";
  if (v === "pro") return "pro";
  if (v === "ultra") return "ultra";
  return null;
}

/** Resolve open-scope: API/generated value → DOC_ACCESS map → all. */
export function resolveDocAccess(
  slug: string,
  name: string,
  fromApi?: string | null,
): DocAccess {
  return (
    normalizeDocAccess(fromApi) ||
    DOC_ACCESS[`${slug}/${name}`] ||
    "all"
  );
}

export function docAccessLabel(access: DocAccess): string {
  return DOC_ACCESS_LABEL[access];
}

export const docsCategorySummary: Record<string, string> = {
  brokers: "期货公司、仿真柜台与交易所的 CTP 接入知识，以及本仓库参考实现的对接说明。",
  marketdata: "CTP 行情从柜台到浏览器的数据通路：订阅、归一化、WebSocket 合同与 mock / CTP 降级。",
  trading: "报单、撤单、委托、成交、持仓与资金等交易闭环知识（仿真优先）。",
  risk: "盘前风控规则与检查清单：资金、限价带、手数、交易时段、重复单等。",
  backtest: "历史数据、撮合假设、绩效指标与回测流程说明。",
  guides: "面向搭建某一环节的步骤化教程：本地启动、接行情、WebSocket、仿真闭环等。",
  examples: "可浏览、改造的模块导读与代码片段：优先本仓库 ui / api / marketdata 等。",
  commands: "本机搭建与运维常用命令模板：启动、停止、构建、健康检查与看日志。",
  config: "仿真 / 实盘 profile、前置地址、端口与凭证存放约定（凭证不进仓库）。",
  api: "本站 REST / WebSocket / schemas 接口与消息约定目录。",
  topics: "编辑整理的有序专题合集：入门路径、仿真→实盘、策略与品种笔记。",
  learn: "默认打开操作手册（量化平台演示用法）；另含系统化学习索引。与「搭建手册」分轨。",
  playbook: "默认打开架构文档；从零搭建 → 本地跑通 → 仿真 → 实盘前检查（Ebook）。≠ 系统学习操作手册。",
};

export const docsCategoryGroup: Record<string, "browse" | "learn"> = {
  brokers: "browse",
  marketdata: "browse",
  trading: "browse",
  risk: "browse",
  backtest: "browse",
  guides: "browse",
  examples: "browse",
  commands: "browse",
  config: "browse",
  api: "browse",
  topics: "browse",
  learn: "learn",
  playbook: "learn",
};

/** Drop optional YAML frontmatter so excerpts / titles ignore `access:` etc. */
export function stripDocFrontmatter(src: string): string {
  const text = (src || "").replace(/^\uFEFF/, "");
  if (!text.startsWith("---")) return src || "";
  const lines = text.split(/\r?\n/);
  if (lines[0].trim() !== "---") return src || "";
  for (let i = 1; i < lines.length; i++) {
    if (lines[i].trim() === "---") {
      return lines.slice(i + 1).join("\n").replace(/^\n/, "");
    }
  }
  return src || "";
}

/** Collect prose from markdown (skip headings / tables / code fences). */
export function excerptFromMarkdown(src: string, maxLen = 220): string {
  const parts: string[] = [];
  let inFence = false;
  for (const raw of stripDocFrontmatter(src).split(/\r?\n/)) {
    const line = raw.trim();
    if (line.startsWith("```")) {
      inFence = !inFence;
      continue;
    }
    if (inFence || !line) continue;
    if (line.startsWith("#")) continue;
    if (line.startsWith("|") || line.startsWith(">") || line.startsWith("- ")) continue;
    if (line.startsWith("* ") || line.startsWith("![") || line.startsWith("<!--")) continue;
    const plain = line
      .replace(/!\[[^\]]*]\([^)]*\)/g, "")
      .replace(/\[([^\]]+)]\([^)]*\)/g, "$1")
      .replace(/[`*_~]/g, "")
      .trim();
    if (plain.length < 8) continue;
    parts.push(plain);
    if (parts.join(" ").length >= maxLen) break;
  }
  if (!parts.length) return "点击查看全文。";
  const joined = parts.join(" ");
  return joined.length > maxLen ? `${joined.slice(0, maxLen - 1)}…` : joined;
}

/** Deterministic stub favorites for catalog cards (until real counts exist). */
export function stubFavorites(slug: string, name: string): number {
  let h = 0;
  const key = `${slug}/${name}`;
  for (let i = 0; i < key.length; i++) h = (h * 31 + key.charCodeAt(i)) >>> 0;
  return 12 + (h % 980);
}

export function formatFavorites(n: number): string {
  if (n >= 1000) return `${(n / 1000).toFixed(1).replace(/\.0$/, "")}k`;
  return String(n);
}
