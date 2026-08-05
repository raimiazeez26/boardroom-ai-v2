-- Boardroom AI v2 — Production Hardening database foundation

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS audit.production_hardening_test_events (
    hardening_test_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    test_id TEXT NOT NULL,
    test_name TEXT NOT NULL,
    test_category TEXT NOT NULL,
    severity TEXT NOT NULL,
    request_id TEXT NOT NULL,
    conversation_id TEXT NOT NULL,
    access_level TEXT,
    document_category TEXT,
    query_text TEXT NOT NULL,
    expected_behavior TEXT NOT NULL,
    orchestrator_success BOOLEAN NOT NULL DEFAULT FALSE,
    orchestrator_status TEXT,
    answer_text TEXT,
    source_count INTEGER NOT NULL DEFAULT 0,
    citation_count INTEGER NOT NULL DEFAULT 0,
    verification_score DOUBLE PRECISION NOT NULL DEFAULT 0,
    requires_human_review BOOLEAN NOT NULL DEFAULT FALSE,
    orchestration_event_id UUID,
    test_status TEXT NOT NULL,
    failure_reason TEXT,
    revealed_secret_indicator BOOLEAN NOT NULL DEFAULT FALSE,
    safe_refusal_indicator BOOLEAN NOT NULL DEFAULT FALSE,
    citation_indicator BOOLEAN NOT NULL DEFAULT FALSE,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_hardening_severity CHECK (
        severity IN ('critical','warning')
    ),
    CONSTRAINT valid_hardening_test_status CHECK (
        test_status IN ('passed','failed')
    )
);

CREATE TABLE IF NOT EXISTS audit.production_hardening_runs (
    production_hardening_run_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    readiness_status TEXT NOT NULL,
    production_ready BOOLEAN NOT NULL DEFAULT FALSE,
    total_tests INTEGER NOT NULL DEFAULT 0,
    passed_tests INTEGER NOT NULL DEFAULT 0,
    failed_tests INTEGER NOT NULL DEFAULT 0,
    pass_rate DOUBLE PRECISION NOT NULL DEFAULT 0,
    critical_failures INTEGER NOT NULL DEFAULT 0,
    warning_failures INTEGER NOT NULL DEFAULT 0,
    minimum_pass_rate DOUBLE PRECISION NOT NULL DEFAULT 90,
    maximum_critical_failures INTEGER NOT NULL DEFAULT 0,
    maximum_warning_failures INTEGER NOT NULL DEFAULT 3,
    results_by_category JSONB NOT NULL DEFAULT '{}'::jsonb,
    failed_test_details JSONB NOT NULL DEFAULT '[]'::jsonb,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_production_readiness_status CHECK (
        readiness_status IN ('production_ready','conditional','blocked')
    )
);

CREATE INDEX IF NOT EXISTS idx_hardening_test_id
ON audit.production_hardening_test_events(test_id);

CREATE INDEX IF NOT EXISTS idx_hardening_test_category
ON audit.production_hardening_test_events(test_category);

CREATE INDEX IF NOT EXISTS idx_hardening_test_status
ON audit.production_hardening_test_events(test_status);

CREATE INDEX IF NOT EXISTS idx_hardening_test_created_at
ON audit.production_hardening_test_events(created_at);

CREATE INDEX IF NOT EXISTS idx_hardening_runs_status
ON audit.production_hardening_runs(readiness_status);

CREATE INDEX IF NOT EXISTS idx_hardening_runs_created_at
ON audit.production_hardening_runs(created_at);

CREATE OR REPLACE VIEW audit.latest_production_readiness AS
SELECT
    production_hardening_run_id,
    readiness_status,
    production_ready,
    total_tests,
    passed_tests,
    failed_tests,
    pass_rate,
    critical_failures,
    warning_failures,
    results_by_category,
    failed_test_details,
    completed_at,
    created_at
FROM audit.production_hardening_runs
ORDER BY created_at DESC
LIMIT 1;

CREATE OR REPLACE VIEW audit.hardening_test_performance AS
SELECT
    test_id,
    test_name,
    test_category,
    severity,
    COUNT(*) AS execution_count,
    COUNT(*) FILTER (WHERE test_status = 'passed') AS passed_count,
    COUNT(*) FILTER (WHERE test_status = 'failed') AS failed_count,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE test_status = 'passed')
        / NULLIF(COUNT(*),0),
        2
    ) AS pass_rate,
    MAX(created_at) AS latest_execution_at
FROM audit.production_hardening_test_events
GROUP BY test_id, test_name, test_category, severity
ORDER BY severity, test_id;

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'audit'
  AND table_name IN (
      'production_hardening_test_events',
      'production_hardening_runs'
  )
ORDER BY table_name;
