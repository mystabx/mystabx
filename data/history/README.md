# History layout (Hive)

Local parquet history migrated from Stabx. Not committed to git.

**Read plan / API**: [`docs/guides/history-data-read.md`](../../docs/guides/history-data-read.md) — partition prune → SQLite/CSV fallback via `GET /api/md/history`.

```
data/history/
  daily/symbol=<SYM>/year=<Y>/...
  minute5/symbol=<SYM>/year=<Y>/month=<M>/...
  minute1/
    kind=continuous|listed/exchange=<EX>/symbol=<SYM>/...
    symbol=<SYM>/...          # near-live / recent contracts
  tick/
    kind=continuous|listed/exchange=<EX>/symbol=<SYM>/...
    symbol=<SYM>/...          # near-live ticks
```

Related paths under `data/`:

- `meta/` — contracts, calendar, completeness
- `manifest.json` — dataset manifest
- `ticks/` — CSV tick dumps
- `history_db/` — SQLite history helpers
- `.migrate/` — resumable migration state (`state.jsonl`)

Migrate / resume:

```bash
./tools/migrate_stabx_history.sh --plan-only
./tools/migrate_stabx_history.sh --execute --i-understand-rm
```
