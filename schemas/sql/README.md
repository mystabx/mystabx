# schemas/sql

Relational DDL for the platform authority database (`data/platform/platform.db`).

| File | Role |
|---|---|
| [`platform_v1.sqlite.sql`](./platform_v1.sqlite.sql) | SQLite v1 schema (revision **3**) + solo seed data |
| Design doc | [`docs/database-design.md`](../../docs/database-design.md) |
| Auth / encryption | [`docs/auth-security.md`](../../docs/auth-security.md) |

**Revision 3 highlights:** `sys_users` password hash (Argon2id) + PII ciphertext columns; `sys_refresh_tokens`; `sys_crypto_keys` (metadata only); `schema_migrations.version = 3`.

**Revision 2 (included):** `sys_users` / `sys_roles` / `sys_user_roles` / `sys_menus` / `sys_role_menus`; soft delete on business tables.

Hot-path market/control frames remain FlatBuffers under `schemas/*.fbs` — not SQL.

```bash
mkdir -p data/platform
sqlite3 data/platform/platform.db < schemas/sql/platform_v1.sqlite.sql
```
