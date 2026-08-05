-- Boardroom AI v2 — System Health Monitor database foundation

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS audit.system_health_events (
    system_health_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    overall_status TEXT NOT NULL,
    health_score DOUBLE PRECISION NOT NULL DEFAULT 0,
    checks JSONB NOT NULL DEFAULT '[]'::jsonb,
    issues JSONB NOT NULL DEFAULT '[]'::jsonb,
    critical_issue_count INTEGER NOT NULL DEFAULT 0,
    warning_issue_count INTEGER NOT NULL DEFAULT 0,
    alert_sent BOOLEAN NOT NULL DEFAULT FALSE,
    alert_status TEXT NOT NULL,
    telegram_message_id TEXT,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_system_health_status CHECK (
        overall_status IN ('healthy','warning','critical')
    ),
    CONSTRAINT valid_health_alert_status CHECK (
        alert_status IN ('sent','failed','not_required')
    )
);

CREATE INDEX IF NOT EXISTS idx_system_health_status
ON audit.system_health_events(overall_status);

CREATE INDEX IF NOT EXISTS idx_system_health_created_at
ON audit.system_health_events(created_at);

CREATE INDEX IF NOT EXISTS idx_system_health_alert_sent
ON audit.system_health_events(alert_sent);

-- Useful dashboard view: latest health snapshot.
CREATE OR REPLACE VIEW audit.latest_system_health AS
SELECT
    system_health_event_id,
    overall_status,
    health_score,
    checks,
    issues,
    critical_issue_count,
    warning_issue_count,
    alert_sent,
    alert_status,
    started_at,
    completed_at,
    created_at
FROM audit.system_health_events
ORDER BY created_at DESC
LIMIT 1;

-- Daily operations summary.
CREATE OR REPLACE VIEW audit.daily_operations_summary AS
SELECT
    DATE_TRUNC('day', created_at) AS day,
    COUNT(*) AS health_checks,
    COUNT(*) FILTER (WHERE overall_status = 'healthy') AS healthy_checks,
    COUNT(*) FILTER (WHERE overall_status = 'warning') AS warning_checks,
    COUNT(*) FILTER (WHERE overall_status = 'critical') AS critical_checks,
    AVG(health_score) AS average_health_score
FROM audit.system_health_events
GROUP BY DATE_TRUNC('day', created_at)
ORDER BY day DESC;

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'audit'
  AND table_name = 'system_health_events';
