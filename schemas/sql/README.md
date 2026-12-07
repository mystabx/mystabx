# schemas/sql

Relational DDL for the platform authority database (`data/platform/platform.db`).

| File | Role |
|---|---|
| [`platform_v1.sqlite.sql`](./platform_v1.sqlite.sql) | SQLite v1 schema + solo seed data |
| Design doc | [`docs/database-design.md`](../../docs/database-design.md) |

Hot-path market/control frames remain FlatBuffers under `schemas/*.fbs` — not SQL.

```bash
mkdir -p data/platform
sqlite3 data/platform/platform.db < schemas/sql/platform_v1.sqlite.sql
```
