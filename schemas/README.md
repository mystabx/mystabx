# schemas

Cross-language contracts for mystabx (architecture §3.4 / §8).

| Track | Format | Location |
|---|---|---|
| Hot path IPC | **FlatBuffers** (market / control frames) | `*.fbs` (skeleton: `ipc.skeleton.fbs`) |
| Platform authority DB | **SQL** (SQLite now → MySQL/Postgres later) | [`sql/`](./sql/) · design: [`docs/database-design.md`](../docs/database-design.md) |
| Management APIs | JSON (HTTP) | not stored here |

Control-plane JSON remains acceptable for management APIs.  
IPC `.fbs` expansions land with contract tests under `tests/contracts`.
