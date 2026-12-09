---
access: pro
---

# 多任务并行提交防冲突与防丢改

并行 / 多 Agent 在同一仓库工作时，必须以**不覆盖他人未提交改动、不回滚他人已提交意图**为第一原则。本文件为权威细则；入口见根目录 [`AGENTS.md`](../../AGENTS.md)。双远程推送见 [`.cursor/rules/dual-remote-push.mdc`](../../.cursor/rules/dual-remote-push.mdc)（本地规则，可能被 gitignore）与下文「推送」。

## 编辑前

1. 先跑 `git status`（必要时 `git diff --stat`），弄清**哪些文件已是脏的、归属哪次并行任务**。  
2. 有 remote 跟踪时保持 rebase/pull 意识：推送前确认 `git status` 相对 upstream 的 ahead/behind；落后则先 `git pull --rebase`（或等价合并），**不要**用覆盖工作区的方式「对齐」。  
3. **不要改写、还原、格式化与本任务无关的脏文件**。看到别人的 WIP（例如大段 `docs/product-design.md`、未跟踪实验目录）→ 绕开，留给对方任务收口。  
4. 按任务收窄文件所有权：优先只动本需求明确范围内的路径；热点文件（壳层、`tokens.css`、操作手册、`docs-catalog.generated.ts` 等）若已被另一任务占用，先协调或串行，避免无合并的并行重写。

## 编辑中

- 同一文件必须两边都改时：**先取最新内容再改**（pull/rebase 或读当前磁盘版），合并双方意图；禁止「整文件覆盖」或从旧快照写回。  
- 删除 / 恢复同类组件（历史上如 `TradeDeskCta.vue` 反复增删）必须先确认**当前产品意图与 tip 状态**，不要凭过期对话上下文恢复或再删。  
- 不要 `git restore` / `git checkout --` 大范围清工作区；只还原**自己误改**且确认无他人 hunk 的路径。

## 提交前

1. 再读一遍 `git status` 与 `git diff`（含已暂存）：确认 diff **只含本任务**，且没有把兄弟 Agent 的增删改「冲掉」。  
2. **只 stage 本任务文件**；勿 `git add -A` / `git add .` 扫进无关脏文件或密钥。  
3. 发现同文件混有他人 hunk：拆分 stage（按路径或交互挑选），或先与对方合并意图后再交；**绝不**为了自己的提交干净而丢弃他人改动。  
4. Commit message 一行：`{emoji} [{type}] {中文总结}`（见仓库 / 全局 commit 约定）。

## 推送与失败处理

- 本仓库双远程：优先 `git push origin HEAD`（`origin` 多 `pushurl` 时一次推 Gitee + GitHub）；若 `origin` 仅单侧或需补推，再 `git push github HEAD`。  
- **永不** `git push --force` / `--force-with-lease`（除非用户本句明确要求）。  
- Push 被拒（non-fast-forward）：`git pull --rebase`（或 merge）解决冲突后**再 push**；不要改写已推送历史、不要 reset --hard 清掉别人的 tip。  
- Push 网络失败：原样重试 push；不要因此 amend / rebase 已推送提交。

## 自检清单

- [ ] 编辑前看过 `git status`，未碰无关脏文件  
- [ ] Diff 无意外删除 / 回滚兄弟任务改动  
- [ ] Stage 范围 = 本任务文件 only  
- [ ] 推送用双 remote 约定且未 force  
