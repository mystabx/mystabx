# Agent notes (mystabx)

## 操作手册随功能同步

实现或迭代**用户可见**功能时，须在**同一任务**更新操作手册：

- 正文：`docs/learn/operations-manual.md`  
- 细则：`docs/guides/ops-manual-sync.md`  
- 门户：「系统学习」（`learn`）默认打开该手册；**不要**与「搭建手册」（`playbook`）混淆或互相抢默认落地  

未更新操作手册不得视为功能交付完成（纯内部 / 无操作语义变化除外，见同步约定）。

## 多任务并行提交防冲突与防丢改

并行 / 多 Agent 同仓作业时：

- **编辑前**：`git status`；勿改无关脏文件；热点文件避免无合并的并行重写  
- **提交前**：再读 diff；只 stage 本任务文件；勿回滚兄弟 Agent 的 hunk  
- **同文件冲突**：先 pull/rebase 或合并双方意图；禁止整文件覆盖 / 丢弃他人改动  
- **推送**：`git push origin HEAD`（双 remote）；失败则 rebase/merge 后重试；**永不 force**  

细则：[`docs/guides/multitask-commit-safety.md`](docs/guides/multitask-commit-safety.md)。  
本地 Cursor 规则副本（可能被 gitignore）：`.cursor/rules/multitask-commit-safety.mdc`。
