-- =============================================================================
-- Surveillance SaaS — Local Database Schema (SQLite / SQLCipher)
-- Owner: Data Engineering (Ahmed Sami Fathi)
-- Version: 0.1 (draft for team review)
--
-- Design notes:
--   * One database per site (on-premise, 100% local). Encrypted with SQLCipher.
--   * The Master Agent is the only writer of `events.severity` and
--     `events.decision` — models only produce raw detections.
--   * Zone context decides which PPE model/rules apply (kitchen vs site).
--   * No images or PII ever leave this DB (Fares Cloud gets monthly
--     AES-256 aggregated reports only, generated from `events`/`alerts`).
--   * All timestamps are UTC ISO-8601 text; the app converts to site timezone.
-- =============================================================================

PRAGMA foreign_keys = ON;

-- ---------------------------------------------------------------------------
-- Sites & physical layout
-- ---------------------------------------------------------------------------

CREATE TABLE sites (
    id          INTEGER PRIMARY KEY,
    name        TEXT    NOT NULL,
    site_type   TEXT    NOT NULL CHECK (site_type IN ('restaurant', 'cafe', 'mixed')),
    address     TEXT,
    timezone    TEXT    NOT NULL DEFAULT 'Africa/Cairo',
    created_at  TEXT    NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE zones (
    id           INTEGER PRIMARY KEY,
    site_id      INTEGER NOT NULL REFERENCES sites (id),
    name         TEXT    NOT NULL,                       -- e.g. 'Main Kitchen'
    zone_type    TEXT    NOT NULL CHECK (zone_type IN
                     ('kitchen', 'dining', 'entrance', 'storage',
                      'outdoor', 'work_area', 'other')),
    -- Which PPE world applies here: kitchen gear vs construction gear.
    ppe_profile  TEXT    NOT NULL DEFAULT 'none'
                     CHECK (ppe_profile IN ('kitchen', 'construction', 'none')),
    created_at   TEXT    NOT NULL DEFAULT (datetime('now')),
    UNIQUE (site_id, name)
);

CREATE TABLE cameras (
    id           INTEGER PRIMARY KEY,
    site_id      INTEGER NOT NULL REFERENCES sites (id),
    zone_id      INTEGER REFERENCES zones (id),          -- NULL until assigned
    name         TEXT    NOT NULL,
    rtsp_url     TEXT    NOT NULL,                       -- stored encrypted (SQLCipher)
    fps          INTEGER NOT NULL DEFAULT 25 CHECK (fps > 0),
    width        INTEGER,
    height       INTEGER,
    is_active    INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    created_at   TEXT    NOT NULL DEFAULT (datetime('now')),
    UNIQUE (site_id, name)
);

CREATE TABLE shifts (
    id           INTEGER PRIMARY KEY,
    site_id      INTEGER NOT NULL REFERENCES sites (id),
    name         TEXT    NOT NULL,                       -- e.g. 'Morning'
    start_time   TEXT    NOT NULL,                       -- 'HH:MM' local
    end_time     TEXT    NOT NULL,                       -- 'HH:MM' local
    days_of_week TEXT    NOT NULL DEFAULT '0,1,2,3,4,5,6',  -- 0 = Monday
    UNIQUE (site_id, name)
);

-- ---------------------------------------------------------------------------
-- Models, datasets, versions, training (Data Engineering registry)
-- ---------------------------------------------------------------------------

CREATE TABLE models (
    id          INTEGER PRIMARY KEY,
    name        TEXT    NOT NULL UNIQUE,   -- fire_smoke | flood_water |
                                           -- ppe_kitchen | ppe_construction
    display_name TEXT   NOT NULL,
    task        TEXT    NOT NULL DEFAULT 'object_detection',
    classes_json TEXT   NOT NULL,          -- ordered class list, e.g. ["fire","smoke"]
    current_version_id INTEGER REFERENCES model_versions (id),  -- forward ref (SQLite allows)
    created_at  TEXT    NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE datasets (
    id           INTEGER PRIMARY KEY,
    model_id     INTEGER NOT NULL REFERENCES models (id),
    version      TEXT    NOT NULL,                       -- 'v1'
    storage_path TEXT    NOT NULL,                       -- Drive / local path
    image_count  INTEGER NOT NULL DEFAULT 0,
    box_count    INTEGER NOT NULL DEFAULT 0,
    class_counts_json TEXT,                              -- {"fire": 16174, ...}
    qa_report_path    TEXT,                              -- merge / audit report
    audit_status TEXT    NOT NULL DEFAULT 'pending'
                     CHECK (audit_status IN ('pending', 'pass', 'pass_with_notes', 'fail')),
    notes        TEXT,
    created_at   TEXT    NOT NULL DEFAULT (datetime('now')),
    UNIQUE (model_id, version)
);

CREATE TABLE model_versions (
    id            INTEGER PRIMARY KEY,
    model_id      INTEGER NOT NULL REFERENCES models (id),
    dataset_id    INTEGER REFERENCES datasets (id),      -- trained on
    version       TEXT    NOT NULL,                      -- 'v1.0'
    weights_path  TEXT    NOT NULL,                      -- local path to .pt/.onnx
    metrics_json  TEXT,        -- {"map50": ..., "map50_95": ..., per-class...}
    status        TEXT    NOT NULL DEFAULT 'candidate'
                      CHECK (status IN ('candidate', 'active', 'archived', 'rolled_back')),
    trained_at    TEXT,
    created_at    TEXT    NOT NULL DEFAULT (datetime('now')),
    UNIQUE (model_id, version)
);

CREATE TABLE training_runs (
    id              INTEGER PRIMARY KEY,
    model_id        INTEGER NOT NULL REFERENCES models (id),
    dataset_id      INTEGER REFERENCES datasets (id),
    base_version_id INTEGER REFERENCES model_versions (id),  -- fine-tuned from
    result_version_id INTEGER REFERENCES model_versions (id), -- produced
    trigger_type    TEXT    NOT NULL DEFAULT 'manual'
                        CHECK (trigger_type IN ('manual', 'weekly_cron', 'feedback_batch')),
    status          TEXT    NOT NULL DEFAULT 'queued'
                        CHECK (status IN ('queued', 'running', 'succeeded', 'failed')),
    config_json     TEXT,        -- epochs, imgsz, batch, seed, lr...
    metrics_json    TEXT,
    started_at      TEXT,
    finished_at     TEXT,
    log_path        TEXT,
    created_at      TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- ---------------------------------------------------------------------------
-- Master Agent rules (site context applied on top of raw detections)
-- ---------------------------------------------------------------------------

CREATE TABLE rules (
    id              INTEGER PRIMARY KEY,
    zone_id         INTEGER NOT NULL REFERENCES zones (id),
    model_id        INTEGER NOT NULL REFERENCES models (id),
    event_class     TEXT    NOT NULL,          -- class name from the model
    shift_id        INTEGER REFERENCES shifts (id),  -- NULL = all shifts
    min_confidence  REAL    NOT NULL DEFAULT 0.50 CHECK (min_confidence BETWEEN 0 AND 1),
    severity        TEXT    NOT NULL DEFAULT 'medium'
                        CHECK (severity IN ('low', 'medium', 'high', 'critical')),
    cooldown_sec    INTEGER NOT NULL DEFAULT 60,     -- anti alert-spam
    is_enabled      INTEGER NOT NULL DEFAULT 1 CHECK (is_enabled IN (0, 1)),
    created_at      TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- ---------------------------------------------------------------------------
-- Runtime: events -> alerts -> feedback
-- ---------------------------------------------------------------------------

CREATE TABLE events (
    id              INTEGER PRIMARY KEY,
    camera_id       INTEGER NOT NULL REFERENCES cameras (id),
    zone_id         INTEGER REFERENCES zones (id),       -- denormalised at insert
    model_version_id INTEGER REFERENCES model_versions (id),
    event_class     TEXT    NOT NULL,                    -- fire | smoke | ...
    confidence      REAL    NOT NULL CHECK (confidence BETWEEN 0 AND 1),
    bbox_json       TEXT,                                -- {"x":..,"y":..,"w":..,"h":..} normalised
    frame_path      TEXT,                                -- LOCAL snapshot path only
    occurred_at     TEXT    NOT NULL,                    -- detection time (UTC)
    -- Master Agent enrichment:
    severity        TEXT    CHECK (severity IN ('low', 'medium', 'high', 'critical')),
    decision        TEXT    NOT NULL DEFAULT 'pending'
                        CHECK (decision IN ('pending', 'alert', 'suppressed', 'correlated')),
    correlation_id  TEXT,                                -- groups related events
    rule_id         INTEGER REFERENCES rules (id),
    raw_json        TEXT,                                -- full detector payload
    created_at      TEXT    NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX idx_events_time        ON events (occurred_at);
CREATE INDEX idx_events_camera_time ON events (camera_id, occurred_at);
CREATE INDEX idx_events_class_time  ON events (event_class, occurred_at);
CREATE INDEX idx_events_decision    ON events (decision, occurred_at);

CREATE TABLE alerts (
    id              INTEGER PRIMARY KEY,
    event_id        INTEGER NOT NULL REFERENCES events (id),
    severity        TEXT    NOT NULL CHECK (severity IN ('low', 'medium', 'high', 'critical')),
    channel         TEXT    NOT NULL DEFAULT 'dashboard'
                        CHECK (channel IN ('dashboard', 'fcm_push', 'both')),
    sent_at         TEXT,
    acknowledged_by TEXT,
    acknowledged_at TEXT,
    resolved_at     TEXT,
    created_at      TEXT    NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX idx_alerts_event ON alerts (event_id);

-- Human verdicts on events — the fuel of the supervised fine-tune loop.
CREATE TABLE feedback (
    id              INTEGER PRIMARY KEY,
    event_id        INTEGER NOT NULL REFERENCES events (id),
    verdict         TEXT    NOT NULL CHECK (verdict IN ('true_positive', 'false_positive')),
    corrected_class TEXT,                -- if the model named the wrong class
    corrected_bbox_json TEXT,
    notes           TEXT,
    collected_by    TEXT,
    used_in_run_id  INTEGER REFERENCES training_runs (id),  -- consumed by a run
    created_at      TEXT    NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX idx_feedback_unused ON feedback (verdict, used_in_run_id);

-- ---------------------------------------------------------------------------
-- Misc
-- ---------------------------------------------------------------------------

CREATE TABLE settings (
    key         TEXT PRIMARY KEY,
    value       TEXT,
    updated_at  TEXT NOT NULL DEFAULT (datetime('now'))
);
