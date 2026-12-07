-- mystabx platform.db schema v1 (SQLite) — revision 4
-- Authoritative path: data/platform/platform.db
-- Design: docs/database-design.md · docs/auth-security.md
-- Portable toward MySQL: explicit PKs, TEXT ISO-8601 timestamps, INTEGER 0/1 booleans,
-- JSON-as-TEXT, decimal-as-TEXT. Avoid SQLite-only AUTOINCREMENT reliance for app IDs.
-- Soft delete: business tables carry is_deleted + deleted_at.
-- Non-FK natural keys: partial UNIQUE WHERE is_deleted = 0 (often scoped by tenant_id).
-- FK-parent business keys keep hard UNIQUE (soft-delete keeps key).
-- Auth: password_hash is Argon2id (never reversible). PII columns hold enc:v1 envelopes.
-- Multi-tenant: sys_tenants + tenant_id on tenant-owned rows; RBAC/menus scoped by tenant.
-- Org/dept isolation: sys_depts tree + roles/users.data_scope (+ sys_role_depts for custom).
-- Crypto key material and JWT secrets live outside this DB (data/secrets/, env).
-- MySQL mapping: see docs/database-design.md §5.
-- Apply with: sqlite3 data/platform/platform.db < schemas/sql/platform_v1.sqlite.sql
-- Settings JSON key studio_api_url was renamed from research_api_url.
-- Existing local DBs: rewrite that key in settings.value_json (or re-seed);
-- this file does not auto-migrate already-applied databases.

PRAGMA foreign_keys = ON;

BEGIN;

-- ---------------------------------------------------------------------------
-- Schema bookkeeping (not a soft-deletable business table)
-- ---------------------------------------------------------------------------
CREATE TABLE schema_migrations (
  version       TEXT NOT NULL PRIMARY KEY,
  applied_at    TEXT NOT NULL,                 -- ISO-8601 UTC
  description   TEXT NOT NULL
);

-- ---------------------------------------------------------------------------
-- Tenants & org/dept tree (architecture D7)
-- ---------------------------------------------------------------------------
CREATE TABLE sys_tenants (
  id           TEXT NOT NULL PRIMARY KEY,
  code         TEXT NOT NULL,                   -- business key, e.g. local
  name         TEXT NOT NULL,
  status       TEXT NOT NULL DEFAULT 'active'
               CHECK (status IN ('active', 'disabled')),
  is_deleted   INTEGER NOT NULL DEFAULT 0
               CHECK (is_deleted IN (0, 1)),
  deleted_at   TEXT,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL
);

CREATE UNIQUE INDEX uq_sys_tenants_code_active
  ON sys_tenants(code) WHERE is_deleted = 0;

-- Org / department tree within a tenant (unified org tree; product: 组织/部门)
CREATE TABLE sys_depts (
  id           TEXT NOT NULL PRIMARY KEY,
  tenant_id    TEXT NOT NULL,
  parent_id    TEXT,                            -- NULL = tenant root
  code         TEXT NOT NULL,                   -- unique per tenant among active
  name         TEXT NOT NULL,
  sort_order   INTEGER NOT NULL DEFAULT 0,
  status       TEXT NOT NULL DEFAULT 'active'
               CHECK (status IN ('active', 'disabled')),
  is_deleted   INTEGER NOT NULL DEFAULT 0
               CHECK (is_deleted IN (0, 1)),
  deleted_at   TEXT,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (parent_id) REFERENCES sys_depts(id)
);

CREATE UNIQUE INDEX uq_sys_depts_tenant_code_active
  ON sys_depts(tenant_id, code) WHERE is_deleted = 0;
CREATE INDEX idx_sys_depts_tenant ON sys_depts(tenant_id) WHERE is_deleted = 0;
CREATE INDEX idx_sys_depts_parent ON sys_depts(parent_id);

-- ---------------------------------------------------------------------------
-- Auth / RBAC (architecture D7; scoped by tenant)
-- Tables use sys_ prefix; menus + role_menus for menu permission assignment.
-- data_scope on roles/users drives org/dept row filters inside the tenant.
-- ---------------------------------------------------------------------------
CREATE TABLE sys_users (
  id                   TEXT NOT NULL PRIMARY KEY,   -- UUID / opaque id
  tenant_id            TEXT NOT NULL,
  dept_id              TEXT,                         -- primary org/dept node
  username             TEXT NOT NULL,               -- plaintext login key (per tenant)
  password_hash        TEXT,                         -- Argon2id PHC; NULL = unset
  password_algo        TEXT
                       CHECK (password_algo IS NULL OR password_algo = 'argon2id'),
  password_updated_at  TEXT,                         -- ISO-8601 UTC
  display_name         TEXT,                         -- PII ciphertext envelope or NULL
  email_enc            TEXT,                         -- optional PII ciphertext
  phone_enc            TEXT,                         -- optional PII ciphertext
  data_scope           TEXT                          -- NULL = inherit from roles
                       CHECK (data_scope IS NULL OR data_scope IN (
                         'all', 'dept_and_children', 'dept', 'self', 'custom'
                       )),
  status               TEXT NOT NULL DEFAULT 'active'
                       CHECK (status IN ('active', 'disabled')),
  is_local_owner       INTEGER NOT NULL DEFAULT 0
                       CHECK (is_local_owner IN (0, 1)),
  is_deleted           INTEGER NOT NULL DEFAULT 0
                       CHECK (is_deleted IN (0, 1)),
  deleted_at           TEXT,                         -- ISO-8601 UTC; NULL when active
  created_at           TEXT NOT NULL,
  updated_at           TEXT NOT NULL,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (dept_id) REFERENCES sys_depts(id),
  CHECK (
    (password_hash IS NULL AND password_algo IS NULL)
    OR (password_hash IS NOT NULL AND password_algo IS NOT NULL)
  )
);

CREATE UNIQUE INDEX uq_sys_users_tenant_username_active
  ON sys_users(tenant_id, username) WHERE is_deleted = 0;
CREATE INDEX idx_sys_users_tenant ON sys_users(tenant_id) WHERE is_deleted = 0;
CREATE INDEX idx_sys_users_dept ON sys_users(dept_id) WHERE is_deleted = 0;

CREATE TABLE sys_roles (
  id           TEXT NOT NULL PRIMARY KEY,
  tenant_id    TEXT NOT NULL,
  code         TEXT NOT NULL,                   -- owner|analyst|trader|risk_admin|admin (per tenant)
  name         TEXT NOT NULL,
  description  TEXT,
  data_scope   TEXT NOT NULL DEFAULT 'self'
               CHECK (data_scope IN (
                 'all', 'dept_and_children', 'dept', 'self', 'custom'
               )),
  is_deleted   INTEGER NOT NULL DEFAULT 0
               CHECK (is_deleted IN (0, 1)),
  deleted_at   TEXT,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id)
);

CREATE UNIQUE INDEX uq_sys_roles_tenant_code_active
  ON sys_roles(tenant_id, code) WHERE is_deleted = 0;
CREATE INDEX idx_sys_roles_tenant ON sys_roles(tenant_id) WHERE is_deleted = 0;

CREATE TABLE sys_user_roles (
  user_id     TEXT NOT NULL,
  role_id     TEXT NOT NULL,
  granted_at  TEXT NOT NULL,
  granted_by  TEXT,
  is_deleted  INTEGER NOT NULL DEFAULT 0
              CHECK (is_deleted IN (0, 1)),
  deleted_at  TEXT,
  PRIMARY KEY (user_id, role_id),
  FOREIGN KEY (user_id) REFERENCES sys_users(id),
  FOREIGN KEY (role_id) REFERENCES sys_roles(id)
);

CREATE INDEX idx_sys_user_roles_role ON sys_user_roles(role_id);
CREATE INDEX idx_sys_user_roles_active ON sys_user_roles(user_id) WHERE is_deleted = 0;

-- Menu tree + permission codes (directory / menu / button). Tenant-scoped.
-- Assignment via sys_role_menus (roles already carry tenant_id).
CREATE TABLE sys_menus (
  id           TEXT NOT NULL PRIMARY KEY,
  tenant_id    TEXT NOT NULL,
  parent_id    TEXT,                            -- NULL = root
  code         TEXT NOT NULL,                   -- stable menu code (per tenant)
  name         TEXT NOT NULL,
  menu_type    TEXT NOT NULL
               CHECK (menu_type IN ('directory', 'menu', 'button')),
  path         TEXT,                            -- route path (menu)
  component    TEXT,                            -- frontend component
  permission   TEXT,                            -- perm string, e.g. system:user:list
  icon         TEXT,
  sort_order   INTEGER NOT NULL DEFAULT 0,
  is_visible   INTEGER NOT NULL DEFAULT 1
               CHECK (is_visible IN (0, 1)),
  status       TEXT NOT NULL DEFAULT 'active'
               CHECK (status IN ('active', 'disabled')),
  is_deleted   INTEGER NOT NULL DEFAULT 0
               CHECK (is_deleted IN (0, 1)),
  deleted_at   TEXT,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (parent_id) REFERENCES sys_menus(id)
);

CREATE UNIQUE INDEX uq_sys_menus_tenant_code_active
  ON sys_menus(tenant_id, code) WHERE is_deleted = 0;
CREATE INDEX idx_sys_menus_tenant ON sys_menus(tenant_id) WHERE is_deleted = 0;
CREATE INDEX idx_sys_menus_parent ON sys_menus(parent_id);
CREATE INDEX idx_sys_menus_perm ON sys_menus(tenant_id, permission) WHERE is_deleted = 0;

CREATE TABLE sys_role_menus (
  role_id     TEXT NOT NULL,
  menu_id     TEXT NOT NULL,
  granted_at  TEXT NOT NULL,
  granted_by  TEXT,
  is_deleted  INTEGER NOT NULL DEFAULT 0
              CHECK (is_deleted IN (0, 1)),
  deleted_at  TEXT,
  PRIMARY KEY (role_id, menu_id),
  FOREIGN KEY (role_id) REFERENCES sys_roles(id),
  FOREIGN KEY (menu_id) REFERENCES sys_menus(id)
);

CREATE INDEX idx_sys_role_menus_menu ON sys_role_menus(menu_id);
CREATE INDEX idx_sys_role_menus_active ON sys_role_menus(role_id) WHERE is_deleted = 0;

-- Custom data_scope: selected depts for a role (same tenant)
CREATE TABLE sys_role_depts (
  role_id     TEXT NOT NULL,
  dept_id     TEXT NOT NULL,
  tenant_id   TEXT NOT NULL,
  granted_at  TEXT NOT NULL,
  granted_by  TEXT,
  is_deleted  INTEGER NOT NULL DEFAULT 0
              CHECK (is_deleted IN (0, 1)),
  deleted_at  TEXT,
  PRIMARY KEY (role_id, dept_id),
  FOREIGN KEY (role_id) REFERENCES sys_roles(id),
  FOREIGN KEY (dept_id) REFERENCES sys_depts(id),
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id)
);

CREATE INDEX idx_sys_role_depts_dept ON sys_role_depts(dept_id);
CREATE INDEX idx_sys_role_depts_tenant ON sys_role_depts(tenant_id) WHERE is_deleted = 0;
CREATE INDEX idx_sys_role_depts_active ON sys_role_depts(role_id) WHERE is_deleted = 0;

-- Refresh tokens: store only hash of opaque refresh secret (see docs/auth-security.md).
CREATE TABLE sys_refresh_tokens (
  id           TEXT NOT NULL PRIMARY KEY,
  tenant_id    TEXT NOT NULL,
  user_id      TEXT NOT NULL,
  token_hash   TEXT NOT NULL,                 -- SHA-256/blake2 of refresh; never plaintext
  expires_at   TEXT NOT NULL,                 -- ISO-8601 UTC
  revoked_at   TEXT,                           -- ISO-8601 UTC when revoked; NULL=valid
  created_at   TEXT NOT NULL,
  user_agent   TEXT,
  is_deleted   INTEGER NOT NULL DEFAULT 0
               CHECK (is_deleted IN (0, 1)),
  deleted_at   TEXT,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (user_id) REFERENCES sys_users(id)
);

CREATE UNIQUE INDEX uq_sys_refresh_token_hash_active
  ON sys_refresh_tokens(token_hash) WHERE is_deleted = 0;
CREATE INDEX idx_sys_refresh_tokens_user
  ON sys_refresh_tokens(user_id) WHERE is_deleted = 0;
CREATE INDEX idx_sys_refresh_tokens_tenant
  ON sys_refresh_tokens(tenant_id) WHERE is_deleted = 0;

-- Crypto key metadata only — raw key bytes live in data/secrets/ or env (never here).
-- Platform-level (no tenant_id): keys may encrypt PII across tenants on one host.
CREATE TABLE sys_crypto_keys (
  id           TEXT NOT NULL PRIMARY KEY,     -- key_id referenced by enc:v1 envelopes
  purpose      TEXT NOT NULL
               CHECK (purpose IN ('pii', 'jwt_optional_kid')),
  algo         TEXT NOT NULL,                 -- e.g. AES-256-GCM
  status       TEXT NOT NULL DEFAULT 'active'
               CHECK (status IN ('active', 'rotated', 'retired')),
  created_at   TEXT NOT NULL,
  rotated_at   TEXT,
  note         TEXT,
  is_deleted   INTEGER NOT NULL DEFAULT 0
               CHECK (is_deleted IN (0, 1)),
  deleted_at   TEXT
);

CREATE INDEX idx_sys_crypto_keys_purpose_status
  ON sys_crypto_keys(purpose, status) WHERE is_deleted = 0;

-- ---------------------------------------------------------------------------
-- Settings (D7; writes must be audited via platform; tenant-scoped)
-- ---------------------------------------------------------------------------
CREATE TABLE settings (
  id             TEXT NOT NULL PRIMARY KEY,
  tenant_id      TEXT NOT NULL,
  scope          TEXT NOT NULL
                 CHECK (scope IN ('system', 'user')),
  owner_user_id  TEXT,                         -- NULL when scope=system
  key            TEXT NOT NULL,
  value_json     TEXT NOT NULL,                 -- JSON document as TEXT
  is_deleted     INTEGER NOT NULL DEFAULT 0
                 CHECK (is_deleted IN (0, 1)),
  deleted_at     TEXT,
  updated_at     TEXT NOT NULL,
  updated_by     TEXT,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (owner_user_id) REFERENCES sys_users(id),
  CHECK (
    (scope = 'system' AND owner_user_id IS NULL)
    OR (scope = 'user' AND owner_user_id IS NOT NULL)
  )
);

CREATE UNIQUE INDEX uq_settings_system_key
  ON settings(tenant_id, key) WHERE scope = 'system' AND is_deleted = 0;
CREATE UNIQUE INDEX uq_settings_user_key
  ON settings(tenant_id, owner_user_id, key) WHERE scope = 'user' AND is_deleted = 0;
CREATE INDEX idx_settings_owner ON settings(owner_user_id);
CREATE INDEX idx_settings_tenant ON settings(tenant_id) WHERE is_deleted = 0;

-- ---------------------------------------------------------------------------
-- Catalog: products, instruments, calendar, continuous rules (D2)
-- Shared reference data (no tenant_id). Historical bars/ticks stay in Parquet.
-- ---------------------------------------------------------------------------
CREATE TABLE products (
  id                 TEXT NOT NULL PRIMARY KEY,
  product_code       TEXT NOT NULL UNIQUE,      -- e.g. rb, ag, IF (FK parent; soft-delete keeps key)
  exchange           TEXT NOT NULL,             -- SHFE/DCE/CZCE/CFFEX/INE/GFEX
  name               TEXT NOT NULL,
  product_class      TEXT,                      -- commodity|financial|...
  volume_multiple    INTEGER,
  price_tick         TEXT,                      -- decimal string
  currency           TEXT NOT NULL DEFAULT 'CNY',
  is_active          INTEGER NOT NULL DEFAULT 1
                     CHECK (is_active IN (0, 1)),
  is_deleted         INTEGER NOT NULL DEFAULT 0
                     CHECK (is_deleted IN (0, 1)),
  deleted_at         TEXT,
  created_at         TEXT NOT NULL,
  updated_at         TEXT NOT NULL
);

CREATE TABLE instruments (
  id               TEXT NOT NULL PRIMARY KEY,
  instrument_id    TEXT NOT NULL UNIQUE,        -- e.g. rb2501 (FK parent; soft-delete keeps key)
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
  is_deleted       INTEGER NOT NULL DEFAULT 0
                   CHECK (is_deleted IN (0, 1)),
  deleted_at       TEXT,
  created_at       TEXT NOT NULL,
  updated_at       TEXT NOT NULL,
  FOREIGN KEY (product_code) REFERENCES products(product_code)
);

CREATE INDEX idx_instruments_product ON instruments(product_code);
CREATE INDEX idx_instruments_exchange ON instruments(exchange);

CREATE TABLE trading_calendars (
  id                    TEXT NOT NULL PRIMARY KEY,
  calendar_id           TEXT NOT NULL UNIQUE,   -- e.g. CN_FUTURES (FK parent)
  name                  TEXT NOT NULL,
  night_session_rule_id TEXT,                   -- versioned night-session rule
  is_deleted            INTEGER NOT NULL DEFAULT 0
                        CHECK (is_deleted IN (0, 1)),
  deleted_at            TEXT,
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
  is_deleted     INTEGER NOT NULL DEFAULT 0
                 CHECK (is_deleted IN (0, 1)),
  deleted_at     TEXT,
  FOREIGN KEY (calendar_id) REFERENCES trading_calendars(calendar_id),
  UNIQUE (calendar_id, trade_date)
);

CREATE INDEX idx_trading_days_date ON trading_days(trade_date);

CREATE TABLE continuous_rules (
  id            TEXT NOT NULL PRIMARY KEY,
  rule_id       TEXT NOT NULL UNIQUE,           -- e.g. RULE_v1 (FK parent)
  product_code  TEXT,                          -- NULL = multi-product / global
  version       INTEGER NOT NULL,
  spec_json     TEXT NOT NULL,
  is_deleted    INTEGER NOT NULL DEFAULT 0
                CHECK (is_deleted IN (0, 1)),
  deleted_at    TEXT,
  created_at    TEXT NOT NULL,
  created_by    TEXT,
  FOREIGN KEY (product_code) REFERENCES products(product_code)
);

-- ---------------------------------------------------------------------------
-- Data snapshots & gaps (D1/D2 metadata; shared catalog-side; files under data/)
-- ---------------------------------------------------------------------------
CREATE TABLE data_snapshots (
  id              TEXT NOT NULL PRIMARY KEY,
  snapshot_id     TEXT NOT NULL UNIQUE,         -- data_snapshot_id (FK parent)
  description     TEXT,
  manifest_path   TEXT NOT NULL,                -- relative to data/
  checksum        TEXT,
  is_deleted      INTEGER NOT NULL DEFAULT 0
                  CHECK (is_deleted IN (0, 1)),
  deleted_at      TEXT,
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
  is_deleted      INTEGER NOT NULL DEFAULT 0
                  CHECK (is_deleted IN (0, 1)),
  deleted_at      TEXT,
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
  note            TEXT,
  is_deleted      INTEGER NOT NULL DEFAULT 0
                  CHECK (is_deleted IN (0, 1)),
  deleted_at      TEXT
);

CREATE INDEX idx_data_gaps_symbol ON data_gaps(symbol, dataset_kind, start_ts);

-- ---------------------------------------------------------------------------
-- Strategies (architecture §6.1b) — tenant-owned
-- ---------------------------------------------------------------------------
CREATE TABLE strategies (
  id                 TEXT NOT NULL PRIMARY KEY,
  tenant_id          TEXT NOT NULL,
  strategy_id        TEXT NOT NULL UNIQUE,
  name               TEXT NOT NULL,
  owner_user_id      TEXT NOT NULL,
  owner_dept_id      TEXT,                       -- denormalized for data_scope filters
  description        TEXT,
  latest_revision    INTEGER NOT NULL DEFAULT 0,
  is_deleted         INTEGER NOT NULL DEFAULT 0
                     CHECK (is_deleted IN (0, 1)),
  deleted_at         TEXT,
  created_at         TEXT NOT NULL,
  updated_at         TEXT NOT NULL,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (owner_user_id) REFERENCES sys_users(id),
  FOREIGN KEY (owner_dept_id) REFERENCES sys_depts(id)
);

CREATE INDEX idx_strategies_owner ON strategies(owner_user_id);
CREATE INDEX idx_strategies_tenant ON strategies(tenant_id) WHERE is_deleted = 0;
CREATE INDEX idx_strategies_dept ON strategies(owner_dept_id) WHERE is_deleted = 0;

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
  is_deleted      INTEGER NOT NULL DEFAULT 0
                  CHECK (is_deleted IN (0, 1)),
  deleted_at      TEXT,
  FOREIGN KEY (strategy_id) REFERENCES strategies(strategy_id),
  UNIQUE (strategy_id, revision),
  CHECK (source_text IS NOT NULL OR code_path IS NOT NULL)
);

CREATE INDEX idx_strategy_revisions_hash ON strategy_revisions(code_hash);

-- ---------------------------------------------------------------------------
-- Experiments, factor/backtest jobs, artifact index (D4/D5) — tenant-owned
-- ---------------------------------------------------------------------------
CREATE TABLE experiments (
  id                   TEXT NOT NULL PRIMARY KEY,
  tenant_id            TEXT NOT NULL,
  experiment_id        TEXT NOT NULL UNIQUE,
  kind                 TEXT NOT NULL
                       CHECK (kind IN ('factor', 'backtest', 'other')),
  title                TEXT,
  owner_user_id        TEXT,
  owner_dept_id        TEXT,
  strategy_id          TEXT,
  strategy_revision    INTEGER,
  data_snapshot_id     TEXT NOT NULL,
  continuous_rule_id   TEXT,
  code_hash            TEXT,
  engine_version       TEXT,
  params_json          TEXT,
  status               TEXT NOT NULL DEFAULT 'created'
                       CHECK (status IN ('created', 'running', 'succeeded', 'failed', 'cancelled')),
  is_deleted           INTEGER NOT NULL DEFAULT 0
                       CHECK (is_deleted IN (0, 1)),
  deleted_at           TEXT,
  created_at           TEXT NOT NULL,
  created_by           TEXT,
  finished_at          TEXT,
  error_message        TEXT,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (owner_user_id) REFERENCES sys_users(id),
  FOREIGN KEY (owner_dept_id) REFERENCES sys_depts(id),
  FOREIGN KEY (strategy_id) REFERENCES strategies(strategy_id),
  FOREIGN KEY (data_snapshot_id) REFERENCES data_snapshots(snapshot_id),
  FOREIGN KEY (continuous_rule_id) REFERENCES continuous_rules(rule_id)
);

CREATE INDEX idx_experiments_owner ON experiments(owner_user_id);
CREATE INDEX idx_experiments_tenant ON experiments(tenant_id) WHERE is_deleted = 0;
CREATE INDEX idx_experiments_dept ON experiments(owner_dept_id) WHERE is_deleted = 0;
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
  is_deleted      INTEGER NOT NULL DEFAULT 0
                  CHECK (is_deleted IN (0, 1)),
  deleted_at      TEXT,
  created_at      TEXT NOT NULL,
  FOREIGN KEY (experiment_id) REFERENCES experiments(experiment_id)
);

CREATE INDEX idx_experiment_artifacts_exp ON experiment_artifacts(experiment_id);

CREATE TABLE backtest_jobs (
  id                   TEXT NOT NULL PRIMARY KEY,
  tenant_id            TEXT NOT NULL,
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
  is_deleted           INTEGER NOT NULL DEFAULT 0
                       CHECK (is_deleted IN (0, 1)),
  deleted_at           TEXT,
  created_at           TEXT NOT NULL,
  started_at           TEXT,
  finished_at          TEXT,
  created_by           TEXT,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (experiment_id) REFERENCES experiments(experiment_id),
  FOREIGN KEY (strategy_id) REFERENCES strategies(strategy_id),
  FOREIGN KEY (data_snapshot_id) REFERENCES data_snapshots(snapshot_id)
);

CREATE INDEX idx_backtest_jobs_status ON backtest_jobs(status);
CREATE INDEX idx_backtest_jobs_tenant ON backtest_jobs(tenant_id) WHERE is_deleted = 0;
CREATE INDEX idx_backtest_jobs_strategy ON backtest_jobs(strategy_id, strategy_revision);

-- ---------------------------------------------------------------------------
-- Trading accounts & ledger (D6; intraday authority remains Runtime memory)
-- Tenant-owned; data_scope filters via owner_user_id / owner_dept_id.
-- ---------------------------------------------------------------------------
CREATE TABLE trading_accounts (
  id              TEXT NOT NULL PRIMARY KEY,
  tenant_id       TEXT NOT NULL,
  account_id      TEXT NOT NULL UNIQUE,
  broker_id       TEXT,
  channel         TEXT NOT NULL
                  CHECK (channel IN ('sim', 'live', 'backtest')),
  display_name    TEXT,
  currency        TEXT NOT NULL DEFAULT 'CNY',
  owner_user_id   TEXT,
  owner_dept_id   TEXT,
  is_deleted      INTEGER NOT NULL DEFAULT 0
                  CHECK (is_deleted IN (0, 1)),
  deleted_at      TEXT,
  created_at      TEXT NOT NULL,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (owner_user_id) REFERENCES sys_users(id),
  FOREIGN KEY (owner_dept_id) REFERENCES sys_depts(id)
);

CREATE INDEX idx_trading_accounts_tenant ON trading_accounts(tenant_id) WHERE is_deleted = 0;

CREATE TABLE orders (
  id                 TEXT NOT NULL PRIMARY KEY,
  tenant_id          TEXT NOT NULL,
  client_order_id    TEXT NOT NULL UNIQUE,      -- global unique across audit (FK parent)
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
  is_deleted         INTEGER NOT NULL DEFAULT 0
                     CHECK (is_deleted IN (0, 1)),
  deleted_at         TEXT,
  insert_time        TEXT NOT NULL,
  update_time        TEXT NOT NULL,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (account_id) REFERENCES trading_accounts(account_id),
  FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id)
);

CREATE INDEX idx_orders_account_time ON orders(account_id, insert_time);
CREATE INDEX idx_orders_tenant ON orders(tenant_id) WHERE is_deleted = 0;
CREATE INDEX idx_orders_instrument ON orders(instrument_id);
CREATE INDEX idx_orders_trace ON orders(trace_id);
CREATE INDEX idx_orders_status ON orders(status);

CREATE TABLE order_fills (
  id                 TEXT NOT NULL PRIMARY KEY,
  tenant_id          TEXT NOT NULL,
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
  is_deleted         INTEGER NOT NULL DEFAULT 0
                     CHECK (is_deleted IN (0, 1)),
  deleted_at         TEXT,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (client_order_id) REFERENCES orders(client_order_id),
  FOREIGN KEY (account_id) REFERENCES trading_accounts(account_id),
  FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id)
);

CREATE INDEX idx_fills_order ON order_fills(client_order_id);
CREATE INDEX idx_fills_tenant ON order_fills(tenant_id) WHERE is_deleted = 0;
CREATE INDEX idx_fills_account_time ON order_fills(account_id, trade_time);

CREATE TABLE positions (
  id               TEXT NOT NULL PRIMARY KEY,
  tenant_id        TEXT NOT NULL,
  account_id       TEXT NOT NULL,
  instrument_id    TEXT NOT NULL,
  long_volume      INTEGER NOT NULL DEFAULT 0 CHECK (long_volume >= 0),
  short_volume     INTEGER NOT NULL DEFAULT 0 CHECK (short_volume >= 0),
  long_avg_price   TEXT,
  short_avg_price  TEXT,
  asof_time        TEXT NOT NULL,
  is_deleted       INTEGER NOT NULL DEFAULT 0
                   CHECK (is_deleted IN (0, 1)),
  deleted_at       TEXT,
  updated_at       TEXT NOT NULL,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (account_id) REFERENCES trading_accounts(account_id),
  FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id),
  UNIQUE (account_id, instrument_id)
);

CREATE INDEX idx_positions_tenant ON positions(tenant_id) WHERE is_deleted = 0;

CREATE TABLE account_balances (
  id                TEXT NOT NULL PRIMARY KEY,
  tenant_id         TEXT NOT NULL,
  account_id        TEXT NOT NULL UNIQUE,
  balance           TEXT,
  available         TEXT,
  margin            TEXT,
  frozen            TEXT,
  close_profit      TEXT,
  position_profit   TEXT,
  asof_time         TEXT NOT NULL,
  is_deleted        INTEGER NOT NULL DEFAULT 0
                    CHECK (is_deleted IN (0, 1)),
  deleted_at        TEXT,
  updated_at        TEXT NOT NULL,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  FOREIGN KEY (account_id) REFERENCES trading_accounts(account_id)
);

CREATE INDEX idx_account_balances_tenant ON account_balances(tenant_id) WHERE is_deleted = 0;

-- ---------------------------------------------------------------------------
-- Risk config versions (R5; tenant-scoped copies)
-- ---------------------------------------------------------------------------
CREATE TABLE risk_config_versions (
  id             TEXT NOT NULL PRIMARY KEY,
  tenant_id      TEXT NOT NULL,
  version        INTEGER NOT NULL,
  source_path    TEXT,                          -- e.g. config/risk.toml
  content_hash   TEXT NOT NULL,
  content_json   TEXT NOT NULL,                 -- normalized limits
  effective_from TEXT,
  is_deleted     INTEGER NOT NULL DEFAULT 0
                 CHECK (is_deleted IN (0, 1)),
  deleted_at     TEXT,
  created_at     TEXT NOT NULL,
  created_by     TEXT NOT NULL,
  note           TEXT,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id),
  UNIQUE (tenant_id, version)
);

CREATE INDEX idx_risk_config_versions_tenant
  ON risk_config_versions(tenant_id) WHERE is_deleted = 0;

-- ---------------------------------------------------------------------------
-- Audit index (D8); authoritative append stream is data/audit/*.jsonl
-- ---------------------------------------------------------------------------
CREATE TABLE audit_index (
  id                TEXT NOT NULL PRIMARY KEY,
  tenant_id         TEXT,                       -- NULL only for pre-auth / platform events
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
  jsonl_offset      INTEGER,
  is_deleted        INTEGER NOT NULL DEFAULT 0
                    CHECK (is_deleted IN (0, 1)),
  deleted_at        TEXT,
  FOREIGN KEY (tenant_id) REFERENCES sys_tenants(id)
);

CREATE INDEX idx_audit_time ON audit_index(event_time);
CREATE INDEX idx_audit_trace ON audit_index(trace_id);
CREATE INDEX idx_audit_actor ON audit_index(actor);
CREATE INDEX idx_audit_order ON audit_index(client_order_id);
CREATE INDEX idx_audit_tenant ON audit_index(tenant_id) WHERE is_deleted = 0;
CREATE INDEX idx_audit_category ON audit_index(category, event_time);

-- ---------------------------------------------------------------------------
-- Seed: local tenant + root dept + solo owner + baseline roles / menus / settings
-- ---------------------------------------------------------------------------
INSERT INTO sys_tenants (id, code, name, status, is_deleted, deleted_at, created_at, updated_at)
VALUES (
  'tenant-local',
  'local',
  'Local Tenant',
  'active',
  0,
  NULL,
  '1970-01-01T00:00:00Z',
  '1970-01-01T00:00:00Z'
);

INSERT INTO sys_depts (
  id, tenant_id, parent_id, code, name, sort_order, status,
  is_deleted, deleted_at, created_at, updated_at
) VALUES (
  'dept-local-root',
  'tenant-local',
  NULL,
  'ROOT',
  'Local Organization',
  0,
  'active',
  0,
  NULL,
  '1970-01-01T00:00:00Z',
  '1970-01-01T00:00:00Z'
);

INSERT INTO sys_roles (
  id, tenant_id, code, name, description, data_scope,
  is_deleted, deleted_at, created_at, updated_at
) VALUES
  ('role-owner', 'tenant-local', 'owner', 'Local Owner', 'Solo machine owner; research + sim', 'all', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z'),
  ('role-analyst', 'tenant-local', 'analyst', 'Analyst', 'Research / factor / backtest', 'dept_and_children', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z'),
  ('role-trader', 'tenant-local', 'trader', 'Trader', 'Simulation order intents', 'dept', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z'),
  ('role-risk-admin', 'tenant-local', 'risk_admin', 'Risk Admin', 'Risk threshold writes', 'all', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z'),
  ('role-admin', 'tenant-local', 'admin', 'Admin', 'Platform administration', 'all', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z');

-- display_name/email/phone stay NULL until set via authenticated API (stored as enc envelopes).
-- password_hash NULL → solo first-set-password flow (docs/auth-security.md §3.4).
INSERT INTO sys_users (
  id, tenant_id, dept_id, username, password_hash, password_algo, password_updated_at,
  display_name, email_enc, phone_enc, data_scope, status, is_local_owner,
  is_deleted, deleted_at, created_at, updated_at
) VALUES (
  'user-local-owner',
  'tenant-local',
  'dept-local-root',
  'local-owner',
  NULL,
  NULL,
  NULL,
  NULL,
  NULL,
  NULL,
  NULL,
  'active',
  1,
  0,
  NULL,
  '1970-01-01T00:00:00Z',
  '1970-01-01T00:00:00Z'
);

INSERT INTO sys_user_roles (user_id, role_id, granted_at, granted_by, is_deleted, deleted_at) VALUES
  ('user-local-owner', 'role-owner', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('user-local-owner', 'role-analyst', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('user-local-owner', 'role-trader', '1970-01-01T00:00:00Z', 'system', 0, NULL);

INSERT INTO sys_menus (
  id, tenant_id, parent_id, code, name, menu_type, path, component, permission,
  icon, sort_order, is_visible, status, is_deleted, deleted_at, created_at, updated_at
) VALUES
  ('menu-monitor', 'tenant-local', NULL, 'monitor', '交易监视', 'directory', '/monitor', NULL, NULL, 'monitor', 10, 1, 'active', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z'),
  ('menu-studio', 'tenant-local', NULL, 'studio', '研究工作室', 'directory', '/studio', NULL, NULL, 'studio', 20, 1, 'active', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z'),
  ('menu-system', 'tenant-local', NULL, 'system', '系统管理', 'directory', '/system', NULL, NULL, 'setting', 90, 1, 'active', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z'),
  ('menu-system-users', 'tenant-local', 'menu-system', 'system.users', '用户管理', 'menu', '/system/users', 'system/Users', 'system:user:list', NULL, 1, 1, 'active', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z'),
  ('menu-system-roles', 'tenant-local', 'menu-system', 'system.roles', '角色管理', 'menu', '/system/roles', 'system/Roles', 'system:role:list', NULL, 2, 1, 'active', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z'),
  ('menu-system-menus', 'tenant-local', 'menu-system', 'system.menus', '菜单管理', 'menu', '/system/menus', 'system/Menus', 'system:menu:list', NULL, 3, 1, 'active', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z'),
  ('menu-system-depts', 'tenant-local', 'menu-system', 'system.depts', '部门管理', 'menu', '/system/depts', 'system/Depts', 'system:dept:list', NULL, 4, 1, 'active', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z'),
  ('menu-system-tenants', 'tenant-local', 'menu-system', 'system.tenants', '租户管理', 'menu', '/system/tenants', 'system/Tenants', 'system:tenant:list', NULL, 5, 1, 'active', 0, NULL, '1970-01-01T00:00:00Z', '1970-01-01T00:00:00Z');

INSERT INTO sys_role_menus (role_id, menu_id, granted_at, granted_by, is_deleted, deleted_at) VALUES
  ('role-owner', 'menu-monitor', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-owner', 'menu-studio', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-owner', 'menu-system', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-owner', 'menu-system-users', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-owner', 'menu-system-roles', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-owner', 'menu-system-menus', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-owner', 'menu-system-depts', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-owner', 'menu-system-tenants', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-admin', 'menu-system', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-admin', 'menu-system-users', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-admin', 'menu-system-roles', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-admin', 'menu-system-menus', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-admin', 'menu-system-depts', '1970-01-01T00:00:00Z', 'system', 0, NULL),
  ('role-admin', 'menu-system-tenants', '1970-01-01T00:00:00Z', 'system', 0, NULL);

INSERT INTO settings (id, tenant_id, scope, owner_user_id, key, value_json, is_deleted, deleted_at, updated_at, updated_by) VALUES
  (
    'set-system-data-root',
    'tenant-local',
    'system',
    NULL,
    'data.root',
    '"./data"',
    0,
    NULL,
    '1970-01-01T00:00:00Z',
    'system'
  ),
  (
    'set-system-monitor-url',
    'tenant-local',
    'system',
    NULL,
    'monitor.url',
    '"http://127.0.0.1:8787"',
    0,
    NULL,
    '1970-01-01T00:00:00Z',
    'system'
  ),
  (
    'set-user-workspace',
    'tenant-local',
    'user',
    'user-local-owner',
    'workspace',
    -- studio_api_url (formerly research_api_url; update existing local DB JSON manually)
    '{"data_root":"./data","monitor_url":"http://127.0.0.1:8787","studio_api_url":"http://127.0.0.1:8000"}',
    0,
    NULL,
    '1970-01-01T00:00:00Z',
    'system'
  );

INSERT INTO trading_calendars (id, calendar_id, name, night_session_rule_id, is_deleted, deleted_at, created_at, updated_at)
VALUES (
  'cal-cn-futures',
  'CN_FUTURES',
  'China Futures',
  NULL,
  0,
  NULL,
  '1970-01-01T00:00:00Z',
  '1970-01-01T00:00:00Z'
);

INSERT INTO schema_migrations (version, applied_at, description)
VALUES (
  '4',
  '1970-01-01T00:00:00Z',
  'platform_v1 rev4: tenants, depts org tree, tenant-scoped RBAC/menus, data_scope'
);

COMMIT;
