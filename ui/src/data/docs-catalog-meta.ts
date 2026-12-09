/** Portal category page copy — title lives in navConfig; summary here. */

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

/** Collect prose from markdown (skip headings / tables / code fences). */
export function excerptFromMarkdown(src: string, maxLen = 220): string {
  const parts: string[] = [];
  let inFence = false;
  for (const raw of (src || "").split(/\r?\n/)) {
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
