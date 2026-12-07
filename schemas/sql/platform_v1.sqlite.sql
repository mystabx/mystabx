-- mystabx platform.db schema v1 (SQLite)
-- Authoritative path: data/platform/platform.db
-- Design: docs/database-design.md
-- Portable toward MySQL: explicit PKs, TEXT ISO-8601 timestamps, INTEGER 0/1 booleans,
-- JSON-as-TEXT, decimal-as-TEXT. Avoid SQLite-only AUTOINCREMENT reliance for app IDs.
-- Apply with: sqlite3 data/platform/platform.db < schemas/sql/platform_v1.sqlite.sql

PRAGMA foreign_keys = ON;

BEGIN;

-- ---------------------------------------------------------------------------
-- Schema bookkeeping
-- ---------------------------------------------------------------------------
CREATE TABLE schema_migrations (
  version       TEXT NOT NULL PRIMARY KEY,
  applied_at    TEXT NOT NULL,                 -- ISO-8601 UTC
  description   TEXT NOT NULL
);

-- ---------------------------------------------------------------------------
-- Auth / RBAC (architecture D7; solo defaults to one local owner)
-- ---------------------------------------------------------------------------
CREATE TABLE users (
  id              TEXT NOT NULL PRIMARY KEY,   -- UUID / opaque id
  username        TEXT NOT NULL UNIQUE,
  display_name    TEXT,
  status          TEXT NOT NULL DEFAULT 'active'
                  CHECK (status IN ('active', 'disabled')),
  is_local_owner  INTEGER NOT NULL DEFAULT 0
                  CHECK (is_local_owner IN (0, 1)),
  created_at      TEXT NOT NULL,
  updated_at      TEXT NOT NULL
);

CREATE TABLE roles (
  id           TEXT NOT NULL PRIMARY KEY,
  code         TEXT NOT NULL UNIQUE,           -- owner|researcher|trader|risk_admin|admin
  name         TEXT NOT NULL,
  description  TEXT
);

CREATE TABLE user_roles (
  user_id     TEXT NOT NULL,
  role_id     TEXT NOT NULL,
  granted_at  TEXT NOT NULL,
  granted_by  TEXT,
  PRIMARY KEY (user_id, role_id),
  FOREIGN KEY (user_id) REFERENCES users(id),
  FOREIGN KEY (role_id) REFERENCES roles(id)
);

CREATE INDEX idx_user_roles_role ON user_roles(role_id);

-- ---------------------------------------------------------------------------
-- Settings (D7; writes must be audited via platform)
-- ---------------------------------------------------------------------------
CREATE TABLE settings (
  id             TEXT NOT NULL PRIMARY KEY,
  scope          TEXT NOT NULL
                 CHECK (scope IN ('system', 'user')),
  owner_user_id  TEXT,                         -- NULL when scope=system
  key            TEXT NOT NULL,
  value_json     TEXT NOT NULL,                 -- JSON document as TEXT
  updated_at     TEXT NOT NULL,
  updated_by     TEXT,
  FOREIGN KEY (owner_user_id) REFERENCES users(id),
  CHECK (
    (scope = 'system' AND owner_user_id IS NULL)
    OR (scope = 'user' AND owner_user_id IS NOT NULL)
  )
);

-- SQLite UNIQUE treats NULLs as distinct; use partial uniques (MySQL: see docs).
CREATE UNIQUE INDEX uq_settings_system_key ON settings(key) WHERE scope = 'system';
CREATE UNIQUE INDEX uq_settings_user_key ON settings(owner_user_id, key) WHERE scope = 'user';
CREATE INDEX idx_settings_owner ON settings(owner_user_id);

-- ---------------------------------------------------------------------------
-- Catalog: products, instruments, calendar, continuous rules (D2)
-- Historical bars/ticks stay in Parquet; only metadata lives here.
-- ---------------------------------------------------------------------------
CREATE TABLE products (
  id                 TEXT NOT NULL PRIMARY KEY,
  product_code       TEXT NOT NULL UNIQUE,      -- e.g. rb, ag, IF
  exchange           TEXT NOT NULL,             -- SHFE/DCE/CZCE/CFFEX/INE/GFEX
  name               TEXT NOT NULL,
  product_class      TEXT,                      -- commodity|financial|...
  volume_multiple    INTEGER,
  price_tick         TEXT,                      -- decimal string
  currency           TEXT NOT NULL DEFAULT 'CNY',
  is_active          INTEGER NOT NULL DEFAULT 1
                     CHECK (is_active IN (0, 1)),
  created_at         TEXT NOT NULL,
  updated_at         TEXT NOT NULL
);

CREATE TABLE instruments (
  id               TEXT NOT NULL PRIMARY KEY,
  instrument_id    TEXT NOT NULL UNIQUE,        -- e.g. rb2501
  product_code     TEXT NOT NULL,
  exchange         TEXT NOT NULL,
  symbol           TEXT NOT NULL,               -- display / CTP InstrumentID
  delivery_year    INTEGER,
  delivery_month   INTEGER,
  list_date        TEXT,                        -- YYYY-MM-DD
  expire_date      TEXT,                        -- YYYY-MM-DD
  is_trading       INTEGER NOT NULL DEFAULT 1
                   CHECK (is_trading IN (0, 1)),
  meta_json        TEXT,                        -- optional CTP/extension fields
  created_at       TEXT NOT NULL,
  updated_at       TEXT NOT NULL,
  FOREIGN KEY (product_code) REFERENCES products(product_code)
);

CREATE INDEX idx_instruments_product ON instruments(product_code);
CREATE INDEX idx_instruments_exchange ON instruments(exchange);

CREATE TABLE trading_calendars (
  id                    TEXT NOT NULL PRIMARY KEY,
  calendar_id           TEXT NOT NULL UNIQUE,   -- e.g. CN_FUTURES
  name                  TEXT NOT NULL,
  night_session_rule_id TEXT,                   -- versioned night-session rule
  created_at            TEXT NOT NULL,
  updated_at            TEXT NOT NULL
);

CREATE TABLE trading_days (
  id             TEXT NOT NULL PRIMARY KEY,
  calendar_id    TEXT NOT NULL,
  trade_date     TEXT NOT NULL,                 -- YYYY-MM-DD
  is_trading_day INTEGER NOT NULL
                 CHECK (is_trading_day IN (0, 1)),
  note           TEXT,
  FOREIGN KEY (calendar_id) REFERENCES trading_calendars(calendar_id),
  UNIQUE (calendar_id, trade_date)
);

CREATE INDEX idx_trading_days_date ON trading_days(trade_date);

CREATE TABLE continuous_rules (
  id            TEXT NOT NULL PRIMARY KEY,
  rule_id       TEXT NOT NULL UNIQUE,           -- e.g. RULE_v1
  product_code  TEXT,                          -- NULL = multi-product / global
  version       INTEGER NOT NULL,
  spec_json     TEXT NOT NULL,
  created_at    TEXT NOT NULL,
  created_by    TEXT,
  FOREIGN KEY (product_code) REFERENCES products(product_code)
);

-- ---------------------------------------------------------------------------
-- Data snapshots & gaps (D1/D2 metadata; files under data/manifests + Parquet)
-- ---------------------------------------------------------------------------
CREATE TABLE data_snapshots (
  id              TEXT NOT NULL PRIMARY KEY,
  snapshot_id     TEXT NOT NULL UNIQUE,         -- data_snapshot_id
  description     TEXT,
  manifest_path   TEXT NOT NULL,                -- relative to data/
  checksum        TEXT,
  created_at      TEXT NOT NULL,
  created_by      TEXT
);

CREATE TABLE data_snapshot_entries (
  id              TEXT NOT NULL PRIMARY KEY,
  snapshot_id     TEXT NOT NULL,
  dataset_kind    TEXT NOT NULL
                  CHECK (dataset_kind IN ('ticks', 'bars', 'depth', 'meta', 'other')),
  symbol          TEXT,
  freq            TEXT,                         -- e.g. 1m, 1d; NULL for ticks/meta
  relative_path   TEXT NOT NULL,
  checksum        TEXT,
  byte_size       INTEGER,
  FOREIGN KEY (snapshot_id) REFERENCES data_snapshots(snapshot_id)
);

CREATE INDEX idx_snapshot_entries_snap ON data_snapshot_entries(snapshot_id);
CREATE INDEX idx_snapshot_entries_symbol ON data_snapshot_entries(symbol, dataset_kind, freq);

CREATE TABLE data_gaps (
  id              TEXT NOT NULL PRIMARY KEY,
  symbol          TEXT NOT NULL,
  dataset_kind    TEXT NOT NULL
                  CHECK (dataset_kind IN ('ticks', 'bars', 'depth', 'other')),
  freq            TEXT,
  start_ts        TEXT NOT NULL,                -- event-time ISO-8601 or exchange ts
  end_ts          TEXT NOT NULL,
  severity        TEXT NOT NULL DEFAULT 'warning'
                  CHECK (severity IN ('info', 'warning', 'error')),
  reported_at     TEXT NOT NULL,
  resolved_at     TEXT,
  note            TEXT
);

CREATE INDEX idx_data_gaps_symbol ON data_gaps(symbol, dataset_kind, start_ts);

-- ---------------------------------------------------------------------------
-- Strategies (architecture §6.1b)
-- ---------------------------------------------------------------------------
CREATE TABLE strategies (
  id                 TEXT NOT NULL PRIMARY KEY,
  strategy_id        TEXT NOT NULL UNIQUE,
  name               TEXT NOT NULL,
  owner_user_id      TEXT NOT NULL,
  description        TEXT,
  latest_revision    INTEGER NOT NULL DEFAULT 0,
  created_at         TEXT NOT NULL,
  updated_at         TEXT NOT NULL,
  FOREIGN KEY (owner_user_id) REFERENCES users(id)
);

CREATE INDEX idx_strategies_owner ON strategies(owner_user_id);

CREATE TABLE strategy_revisions (
  id              TEXT NOT NULL PRIMARY KEY,
  strategy_id     TEXT NOT NULL,
  revision        INTEGER NOT NULL,
  code_hash       TEXT NOT NULL,
  source_text     TEXT,                         -- small/medium scripts; optional
  code_path       TEXT,                         -- data/artifacts/strategies/<id>/rN.py
  comment         TEXT,
  created_by      TEXT NOT NULL,
  created_at      TEXT NOT NULL,
  FOREIGN KEY (strategy_id) REFERENCES strategies(strategy_id),
  UNIQUE (strategy_id, revision),
  CHECK (source_text IS NOT NULL OR code_path IS NOT NULL)
);

CREATE INDEX idx_strategy_revisions_hash ON strategy_revisions(code_hash);

-- ---------------------------------------------------------------------------
-- Experiments, factor/backtest jobs, artifact index (D4/D5)
-- Large matrices/reports stay on disk under data/artifacts|factors.
-- ---------------------------------------------------------------------------
CREATE TABLE experiments (
  id                   TEXT NOT NULL PRIMARY KEY,
  experiment_id        TEXT NOT NULL UNIQUE,
  kind                 TEXT NOT NULL
                       CHECK (kind IN ('factor', 'backtest', 'other')),
  title                TEXT,
  owner_user_id        TEXT,
  strategy_id          TEXT,
  strategy_revision    INTEGER,
  data_snapshot_id     TEXT NOT NULL,
  continuous_rule_id   TEXT,
  code_hash            TEXT,
  engine_version       TEXT,
  params_json          TEXT,
  status               TEXT NOT NULL DEFAULT 'created'
                       CHECK (status IN ('created', 'running', 'succeeded', 'failed', 'cancelled')),
  created_at           TEXT NOT NULL,
  created_by           TEXT,
  finished_at          TEXT,
  error_message        TEXT,
  FOREIGN KEY (owner_user_id) REFERENCES users(id),
  FOREIGN KEY (strategy_id) REFERENCES strategies(strategy_id),
  FOREIGN KEY (data_snapshot_id) REFERENCES data_snapshots(snapshot_id),
  FOREIGN KEY (continuous_rule_id) REFERENCES continuous_rules(rule_id)
);

CREATE INDEX idx_experiments_owner ON experiments(owner_user_id);
CREATE INDEX idx_experiments_kind_status ON experiments(kind, status);
CREATE INDEX idx_experiments_snapshot ON experiments(data_snapshot_id);

CREATE TABLE experiment_artifacts (
  id              TEXT NOT NULL PRIMARY KEY,
  experiment_id   TEXT NOT NULL,
  artifact_kind   TEXT NOT NULL
                  CHECK (artifact_kind IN (
                    'report', 'equity', 'fills', 'positions', 'factors', 'logs', 'other'
                  )),
  relative_path   TEXT NOT NULL,                -- under data/
  content_type    TEXT,
  checksum        TEXT,
  created_at      TEXT NOT NULL,
  FOREIGN KEY (experiment_id) REFERENCES experiments(experiment_id)
);

CREATE INDEX idx_experiment_artifacts_exp ON experiment_artifacts(experiment_id);

CREATE TABLE backtest_jobs (
  id                   TEXT NOT NULL PRIMARY KEY,
  job_id               TEXT NOT NULL UNIQUE,
  experiment_id        TEXT,
  strategy_id          TEXT NOT NULL,
  strategy_revision    INTEGER NOT NULL,
  data_snapshot_id     TEXT NOT NULL,
  symbols_json         TEXT NOT NULL,           -- JSON array of instrument_id
  start_date           TEXT,                    -- YYYY-MM-DD
  end_date             TEXT,
  cost_model_json      TEXT,
  status               TEXT NOT NULL DEFAULT 'queued'
                       CHECK (status IN ('queued', 'running', 'succeeded', 'failed', 'cancelled')),
  worker_id            TEXT,
  trace_id             TEXT,
  error_message        TEXT,
  created_at           TEXT NOT NULL,
  started_at           TEXT,
  finished_at          TEXT,
  created_by           TEXT,
  FOREIGN KEY (experiment_id) REFERENCES experiments(experiment_id),
  FOREIGN KEY (strategy_id) REFERENCES strategies(strategy_id),
  FOREIGN KEY (data_snapshot_id) REFERENCES data_snapshots(snapshot_id)
);

CREATE INDEX idx_backtest_jobs_status ON backtest_jobs(status);
CREATE INDEX idx_backtest_jobs_strategy ON backtest_jobs(strategy_id, strategy_revision);

-- ---------------------------------------------------------------------------
-- Trading accounts & ledger (D6; intraday authority remains Runtime memory)
-- ---------------------------------------------------------------------------
CREATE TABLE trading_accounts (
  id              TEXT NOT NULL PRIMARY KEY,
  account_id      TEXT NOT NULL UNIQUE,
  broker_id       TEXT,
  channel         TEXT NOT NULL
                  CHECK (channel IN ('sim', 'live', 'backtest')),
  display_name    TEXT,
  currency        TEXT NOT NULL DEFAULT 'CNY',
  owner_user_id   TEXT,
  created_at      TEXT NOT NULL,
  FOREIGN KEY (owner_user_id) REFERENCES users(id)
);

CREATE TABLE orders (
  id                 TEXT NOT NULL PRIMARY KEY,
  client_order_id    TEXT NOT NULL UNIQUE,      -- global unique across audit
  account_id         TEXT NOT NULL,
  instrument_id      TEXT NOT NULL,
  direction          TEXT NOT NULL
                     CHECK (direction IN ('buy', 'sell')),
  offset_flag        TEXT
                     CHECK (offset_flag IS NULL OR offset_flag IN (
                       'open', 'close', 'close_today', 'close_yesterday'
                     )),
  order_type         TEXT NOT NULL DEFAULT 'limit'
                     CHECK (order_type IN ('limit', 'market', 'other')),
  price              TEXT,                      -- decimal string; NULL for market
  volume             INTEGER NOT NULL CHECK (volume > 0),
  volume_traded      INTEGER NOT NULL DEFAULT 0 CHECK (volume_traded >= 0),
  status             TEXT NOT NULL
                     CHECK (status IN (
                       'PendingNew', 'New', 'PartiallyFilled', 'Filled',
                       'PendingCancel', 'Canceled', 'Rejected'
                     )),
  mode               TEXT NOT NULL
                     CHECK (mode IN ('backtest', 'sim', 'live')),
  strategy_id        TEXT,
  strategy_revision  INTEGER,
  experiment_id      TEXT,
  exchange_order_id  TEXT,
  trace_id           TEXT,
  actor              TEXT,
  reject_reason      TEXT,
  insert_time        TEXT NOT NULL,
  update_time        TEXT NOT NULL,
  FOREIGN KEY (account_id) REFERENCES trading_accounts(account_id),
  FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id)
);

CREATE INDEX idx_orders_account_time ON orders(account_id, insert_time);
CREATE INDEX idx_orders_instrument ON orders(instrument_id);
CREATE INDEX idx_orders_trace ON orders(trace_id);
CREATE INDEX idx_orders_status ON orders(status);

CREATE TABLE order_fills (
  id                 TEXT NOT NULL PRIMARY KEY,
  fill_id            TEXT NOT NULL UNIQUE,
  client_order_id    TEXT NOT NULL,
  account_id         TEXT NOT NULL,
  instrument_id      TEXT NOT NULL,
  direction          TEXT
                     CHECK (direction IS NULL OR direction IN ('buy', 'sell')),
  offset_flag        TEXT,
  price              TEXT NOT NULL,
  volume             INTEGER NOT NULL CHECK (volume > 0),
  commission         TEXT,
  trade_time         TEXT NOT NULL,
  exchange_trade_id  TEXT,
  trace_id           TEXT,
  FOREIGN KEY (client_order_id) REFERENCES orders(client_order_id),
  FOREIGN KEY (account_id) REFERENCES trading_accounts(account_id),
  FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id)
);

CREATE INDEX idx_fills_order ON order_fills(client_order_id);
CREATE INDEX idx_fills_account_time ON order_fills(account_id, trade_time);

-- Current position snapshot (memory remains intraday authority; this is persistence)
CREATE TABLE positions (
  id               TEXT NOT NULL PRIMARY KEY,
  account_id       TEXT NOT NULL,
  instrument_id    TEXT NOT NULL,
  long_volume      INTEGER NOT NULL DEFAULT 0 CHECK (long_volume >= 0),
  short_volume     INTEGER NOT NULL DEFAULT 0 CHECK (short_volume >= 0),
  long_avg_price   TEXT,
  short_avg_price  TEXT,
  asof_time        TEXT NOT NULL,
  updated_at       TEXT NOT NULL,
  FOREIGN KEY (account_id) REFERENCES trading_accounts(account_id),
  FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id),
  UNIQUE (account_id, instrument_id)
);

CREATE TABLE account_balances (
  id                TEXT NOT NULL PRIMARY KEY,
  account_id        TEXT NOT NULL UNIQUE,
  balance           TEXT,
  available         TEXT,
  margin            TEXT,
  frozen            TEXT,
  close_profit      TEXT,
  position_profit   TEXT,
  asof_time         TEXT NOT NULL,
  updated_at        TEXT NOT NULL,
  FOREIGN KEY (account_id) REFERENCES trading_accounts(account_id)
);

-- ---------------------------------------------------------------------------
-- Risk config versions (R5; file may remain risk.toml, DB holds versioned copy)
-- ---------------------------------------------------------------------------
CREATE TABLE risk_config_versions (
  id             TEXT NOT NULL PRIMARY KEY,
  version        INTEGER NOT NULL UNIQUE,
  source_path    TEXT,                          -- e.g. config/risk.toml
  content_hash   TEXT NOT NULL,
  content_json   TEXT NOT NULL,                 -- normalized limits
  effective_from TEXT,
  created_at     TEXT NOT NULL,
  created_by     TEXT NOT NULL,
  note           TEXT
);

-- ---------------------------------------------------------------------------
-- Audit index (D8); authoritative append stream is data/audit/*.jsonl
-- ---------------------------------------------------------------------------
CREATE TABLE audit_index (
  id                TEXT NOT NULL PRIMARY KEY,
  event_id          TEXT NOT NULL UNIQUE,
  event_time        TEXT NOT NULL,
  actor             TEXT,
  trace_id          TEXT,
  client_order_id   TEXT,
  category          TEXT NOT NULL
                    CHECK (category IN (
                      'order', 'risk', 'settings', 'auth', 'strategy',
                      'catalog', 'experiment', 'system'
                    )),
  action            TEXT NOT NULL,
  payload_hash      TEXT,
  jsonl_path        TEXT,                       -- relative under data/audit/
  jsonl_offset      INTEGER
);

CREATE INDEX idx_audit_time ON audit_index(event_time);
CREATE INDEX idx_audit_trace ON audit_index(trace_id);
CREATE INDEX idx_audit_actor ON audit_index(actor);
CREATE INDEX idx_audit_order ON audit_index(client_order_id);
CREATE INDEX idx_audit_category ON audit_index(category, event_time);

-- ---------------------------------------------------------------------------
-- Seed: solo local owner + baseline roles/settings
-- ---------------------------------------------------------------------------
INSERT INTO roles (id, code, name, description) VALUES
  ('role-owner', 'owner', 'Local Owner', 'Solo machine owner; research + sim'),
  ('role-researcher', 'researcher', 'Researcher', 'Research / factor / backtest'),
  ('role-trader', 'trader', 'Trader', 'Simulation order intents'),
  ('role-risk-admin', 'risk_admin', 'Risk Admin', 'Risk threshold writes'),
  ('role-admin', 'admin', 'Admin', 'Platform administration');

INSERT INTO users (id, username, display_name, status, is_local_owner, created_at, updated_at)
VALUES (
  'user-local-owner',
  'local-owner',
  'Local Owner',
  'active',
  1,
  '1970-01-01T00:00:00Z',
  '1970-01-01T00:00:00Z'
);

INSERT INTO user_roles (user_id, role_id, granted_at, granted_by) VALUES
  ('user-local-owner', 'role-owner', '1970-01-01T00:00:00Z', 'system'),
  ('user-local-owner', 'role-researcher', '1970-01-01T00:00:00Z', 'system'),
  ('user-local-owner', 'role-trader', '1970-01-01T00:00:00Z', 'system');

INSERT INTO settings (id, scope, owner_user_id, key, value_json, updated_at, updated_by) VALUES
  (
    'set-system-data-root',
    'system',
    NULL,
    'data.root',
    '"./data"',
    '1970-01-01T00:00:00Z',
    'system'
  ),
  (
    'set-system-monitor-url',
    'system',
    NULL,
    'monitor.url',
    '"http://127.0.0.1:8787"',
    '1970-01-01T00:00:00Z',
    'system'
  ),
  (
    'set-user-workspace',
    'user',
    'user-local-owner',
    'workspace',
    '{"data_root":"./data","monitor_url":"http://127.0.0.1:8787","research_api_url":"http://127.0.0.1:8000"}',
    '1970-01-01T00:00:00Z',
    'system'
  );

INSERT INTO trading_calendars (id, calendar_id, name, night_session_rule_id, created_at, updated_at)
VALUES (
  'cal-cn-futures',
  'CN_FUTURES',
  'China Futures',
  NULL,
  '1970-01-01T00:00:00Z',
  '1970-01-01T00:00:00Z'
);

INSERT INTO schema_migrations (version, applied_at, description)
VALUES (
  '1',
  '1970-01-01T00:00:00Z',
  'platform_v1 initial schema'
);

COMMIT;
