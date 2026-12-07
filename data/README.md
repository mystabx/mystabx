# Local data root (see docs/architecture.md §8)
This directory is created for layout; hot/history content stays gitignored.

`platform/platform.db` is created on first studio RBAC admin call (or manually via
`sqlite3 data/platform/platform.db < schemas/sql/platform_v1.sqlite.sql`). Override with
`MYSTABX_PLATFORM_DB`. The `.db` file itself is gitignored.
