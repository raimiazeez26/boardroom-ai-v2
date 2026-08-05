-- Boardroom AI v2 — Consolidated Audit Ledger database foundation

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS audit.consolidated_event_ledger (
    consolidated_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_event_id TEXT NOT NULL,
    correlation_id TEXT NOT NULL,
    entity_id TEXT,
    entity_type TEXT NOT NULL,
    event_type TEXT NOT NULL,
    event_status TEXT NOT NULL,
    event_title TEXT,
    event_payload JSONB NOT NULL DEFAULT '{}'::jsonb,
    event_created_at TIMESTAMPTZ NOT NULL,
    first_consolidated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_consolidated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_consolidated_source
        UNIQUE (event_type, source_event_id)
);

CREATE TABLE IF NOT EXISTS audit.consolidation_runs (
    consolidation_run_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    consolidation_status TEXT NOT NULL,
    lookback_hours INTEGER NOT NULL,
    maximum_events_per_source INTEGER NOT NULL,
    events_consolidated INTEGER NOT NULL DEFAULT 0,
    events_by_type JSONB NOT NULL DEFAULT '{}'::jsonb,
    events_by_status JSONB NOT NULL DEFAULT '{}'::jsonb,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_consolidation_status CHECK (
        consolidation_status IN ('completed','completed_with_failures')
    )
);

CREATE INDEX IF NOT EXISTS idx_consolidated_ledger_correlation
ON audit.consolidated_event_ledger(correlation_id);

CREATE INDEX IF NOT EXISTS idx_consolidated_ledger_entity
ON audit.consolidated_event_ledger(entity_type, entity_id);

CREATE INDEX IF NOT EXISTS idx_consolidated_ledger_event_type
ON audit.consolidated_event_ledger(event_type);

CREATE INDEX IF NOT EXISTS idx_consolidated_ledger_status
ON audit.consolidated_event_ledger(event_status);

CREATE INDEX IF NOT EXISTS idx_consolidated_ledger_event_created
ON audit.consolidated_event_ledger(event_created_at);

CREATE INDEX IF NOT EXISTS idx_consolidation_runs_created
ON audit.consolidation_runs(created_at);

CREATE OR REPLACE VIEW audit.request_trace_timeline AS
SELECT
    correlation_id,
    consolidated_event_id,
    event_type,
    event_status,
    event_title,
    entity_type,
    entity_id,
    event_payload,
    event_created_at
FROM audit.consolidated_event_ledger
ORDER BY correlation_id, event_created_at, consolidated_event_id;

CREATE OR REPLACE VIEW audit.latest_request_traces AS
SELECT
    correlation_id,
    MIN(event_created_at) AS trace_started_at,
    MAX(event_created_at) AS trace_completed_at,
    COUNT(*) AS event_count,
    ARRAY_AGG(event_type ORDER BY event_created_at) AS event_sequence,
    (
        ARRAY_AGG(event_status ORDER BY event_created_at DESC)
    )[1] AS latest_status
FROM audit.consolidated_event_ledger
GROUP BY correlation_id
ORDER BY trace_completed_at DESC;

CREATE OR REPLACE VIEW audit.audit_event_type_summary AS
SELECT
    event_type,
    event_status,
    COUNT(*) AS event_count,
    MIN(event_created_at) AS first_event_at,
    MAX(event_created_at) AS latest_event_at
FROM audit.consolidated_event_ledger
GROUP BY event_type, event_status
ORDER BY event_type, event_count DESC;

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'audit'
  AND table_name IN (
      'consolidated_event_ledger',
      'consolidation_runs'
  )
ORDER BY table_name;
