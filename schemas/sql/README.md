# schemas/sql

Relational DDL for the platform authority database (`data/platform/platform.db`).

| File | Role |
|---|---|
| [`platform_v1.sqlite.sql`](./platform_v1.sqlite.sql) | SQLite v1 schema (revision **2**) + solo seed data |
| Design doc | [`docs/database-design.md`](../../docs/database-design.md) |

**Revision 2 highlights:** `sys_users` / `sys_roles` / `sys_user_roles` / `sys_menus` / `sys_role_menus`; soft delete (`is_deleted`, `deleted_at`) on business tables; `schema_migrations.version = 2`.

Hot-path market/control frames remain FlatBuffers under `schemas/*.fbs` — not SQL.

```bash
mkdir -p data/platform
sqlite3 data/platform/platform.db < schemas/sql/platform_v1.sqlite.sql
```
