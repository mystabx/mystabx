# Commit conventions (local pointer)

Follow Project store workflow: `workflows/git-commit.md` and `preferences.md` for mystabx.

Format: `{emoji} [{type}] {修改总结}`

Allowed types include ✨ `[feat]` · 🎨 `[refactor]` · 🐛 `[fix]` · 📝 `[docs]` · 🔧 `[chore]` · 🔥 `[chore]` · 🔀 `[chore]`.

Cadence: task end with real diff → commit once and push if remote. Counter `~/.cursor/git-task-commit-counter.json` is reset-only (does not gate). This Project has no required frontend pair.

Optional template file: `../.gitmessage` (not wired via `git config`; do not force husky).
