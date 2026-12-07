# schemas/sql

Relational DDL for the platform authority database (`data/platform/platform.db`).

| File | Role |
|---|---|
| [`platform_v1.sqlite.sql`](./platform_v1.sqlite.sql) | SQLite v1 schema (revision **4**) + solo seed data |
| Design doc | [`docs/database-design.md`](../../docs/database-design.md) |
| Auth / encryption | [`docs/auth-security.md`](../../docs/auth-security.md) |

**Revision 4 highlights:** `sys_tenants`；`sys_depts` 组织/部门树；`sys_role_depts`；租户拥有表加 `tenant_id`；角色/用户 `data_scope`；菜单 RBAC 按租户；`schema_migrations.version = 4`。

**Revision 3 (included):** `sys_users` password hash (Argon2id) + PII ciphertext columns；`sys_refresh_tokens`；`sys_crypto_keys`（metadata only）。

**Revision 2 (included):** `sys_users` / `sys_roles` / `sys_user_roles` / `sys_menus` / `sys_role_menus`；soft delete on business tables.

Hot-path market/control frames remain FlatBuffers under `schemas/*.fbs` — not SQL.

```bash
mkdir -p data/platform
sqlite3 data/platform/platform.db < schemas/sql/platform_v1.sqlite.sql
```
