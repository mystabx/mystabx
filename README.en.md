# mystabx

Open-source quantitative trading platform for financial institutions.

- Research foundation (Python, `research/` package root)
- High-performance factor / backtest / strategy runtime (C++, `platform/`)
- CTP simulation & historical data (C++ `platform/gateway`)
- High-volume web UI (Vue 3 + Vite, `ui/`; strategy Python editor + backtest)
- Data storage & interchange (Parquet + SQLite + SHM; see architecture §8)

Repository: https://github.com/mystabx/mystabx.git  
License: MIT No Attribution (see [LICENSE](./LICENSE))

## Documentation

Product and architecture docs are maintained in **Simplified Chinese** (there is no separate English design set yet):

- [Product design](./docs/product-design.md)
- [Architecture](./docs/architecture.md) — **§8 Data storage** · **§6.1b Strategy edit & sandboxed backtest**

## Language & directory boundaries (summary)

| Layer | Directory (by function) | Tech | Responsibility |
|---|---|---|---|
| Research & orchestration | `research/` (`auth`/`settings`/`data`/`factor`, …) | Python | User-facing APIs, notebooks, experiments, ingestion |
| Compute & execution | `platform/` (`engine`/`backtest`/`runtime`, …) | C++ | Factors, backtest, strategy, risk, Monitor; authoritative RBAC/settings/ledger storage |
| Venue connectivity | `platform/gateway` | C++ | CTP (SimNow first); zero-work callbacks |
| Frontend | `ui/` | Vue 3 + Vite | Research & monitoring UI; Monitor/research APIs only — never CTP |
| On-disk data | `data/` | Parquet + SQLite + audit logs | See architecture §8 |

The Python package root is `research/` (e.g. `from research.auth import ...`), bound to `research._engine` via **nanobind** only (no pybind11 dual stack). Market data uses shared-memory FlatBuffers; order/control uses UDS + FlatBuffers.

## Status

This repository starts with design docs and scaffolding; implementation follows the phased roadmap in `docs/`.
