-- Scroll money-SMS sync. Only SMS that passed the phone's bank/UPI filter
-- ever land here: never OTPs, personal chats or login alerts.

CREATE TABLE IF NOT EXISTS devices (
  id            TEXT PRIMARY KEY,
  user_id       TEXT NOT NULL,
  label         TEXT,
  token_hash    TEXT NOT NULL UNIQUE,   -- sha256 hex of the device upload token
  created_at    INTEGER NOT NULL,       -- epoch ms
  last_seen_at  INTEGER
);

CREATE TABLE IF NOT EXISTS money_sms (
  id                 INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id            TEXT NOT NULL,
  device_id          TEXT NOT NULL,
  sms_id             INTEGER NOT NULL,   -- Android provider _id on that device
  thread_id          INTEGER,
  sender             TEXT NOT NULL,
  body               TEXT NOT NULL,
  sms_time           INTEGER NOT NULL,   -- epoch ms
  device_extraction  TEXT,               -- JSON: what the phone's AI said (may be null)
  received_at        INTEGER NOT NULL,
  analysis_status    TEXT NOT NULL DEFAULT 'pending'
                     CHECK (analysis_status IN ('pending', 'analysed', 'not_transaction')),
  analysed_at        INTEGER,
  UNIQUE (user_id, device_id, sms_id)
);
CREATE INDEX IF NOT EXISTS idx_money_sms_user_status_time
  ON money_sms (user_id, analysis_status, sms_time);
CREATE INDEX IF NOT EXISTS idx_money_sms_user_time
  ON money_sms (user_id, sms_time);

CREATE TABLE IF NOT EXISTS analysis (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id         TEXT NOT NULL,
  amount_paise    INTEGER NOT NULL CHECK (amount_paise > 0),
  direction       TEXT NOT NULL CHECK (direction IN ('debit', 'credit', 'transfer')),
  kind            TEXT,                 -- debit | credit | refund | reversal | failed | upcoming
  account_last4   TEXT,
  ref_id          TEXT,
  merchant        TEXT,
  category        TEXT,
  txn_time        INTEGER NOT NULL,     -- epoch ms
  source_sms_ids  TEXT NOT NULL,        -- JSON array of money_sms.id
  dedupe_group    TEXT,                 -- same group = same real transaction
  analysed_by     TEXT NOT NULL,        -- e.g. "claude-daily", "device-ai"
  confidence      REAL,
  notes           TEXT,
  reviewed_at     INTEGER,
  created_at      INTEGER NOT NULL,
  updated_at      INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_analysis_user_time ON analysis (user_id, txn_time);
CREATE UNIQUE INDEX IF NOT EXISTS idx_analysis_user_dedupe
  ON analysis (user_id, dedupe_group) WHERE dedupe_group IS NOT NULL;
