# Commit conventions (local pointer)

Follow Project store workflow: `workflows/git-commit.md` and `preferences.md` for mystabx.

Format: `{emoji} [{type}] {修改总结}`

Cadence: task end with real diff → commit once and push if remote; FE+BE dual → one commit per side. Counter `~/.cursor/git-task-commit-counter.json` is reset-only (does not gate).

Optional template file: `../.gitmessage` (not wired via `git config`; do not force husky).
