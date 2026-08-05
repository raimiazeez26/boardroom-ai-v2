-- Boardroom AI v2 — Review Notifications and SLA database foundation

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS boardroom;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS boardroom.reviewers (
    reviewer_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reviewer_name TEXT NOT NULL UNIQUE,
    display_name TEXT NOT NULL,
    email TEXT,
    telegram_chat_id TEXT,
    review_domains JSONB NOT NULL DEFAULT '[]'::jsonb,
    maximum_open_cases INTEGER NOT NULL DEFAULT 20,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT positive_reviewer_case_limit CHECK (
        maximum_open_cases > 0
    )
);

CREATE TABLE IF NOT EXISTS audit.review_notification_events (
    review_notification_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    review_id UUID NOT NULL,
    request_id TEXT NOT NULL,
    conversation_id TEXT NOT NULL,
    priority TEXT NOT NULL,
    assigned_reviewer TEXT,
    notification_type TEXT NOT NULL,
    destination_chat_id TEXT,
    age_minutes DOUBLE PRECISION NOT NULL DEFAULT 0,
    sla_minutes INTEGER NOT NULL DEFAULT 0,
    minutes_overdue DOUBLE PRECISION NOT NULL DEFAULT 0,
    delivery_status TEXT NOT NULL,
    telegram_message_id TEXT,
    delivery_error TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_review_notification_case
        FOREIGN KEY (review_id)
        REFERENCES boardroom.review_queue(review_id)
        ON DELETE CASCADE,
    CONSTRAINT valid_review_notification_type CHECK (
        notification_type IN (
            'assignment',
            'reminder',
            'escalation',
            'unassigned'
        )
    ),
    CONSTRAINT valid_review_notification_delivery CHECK (
        delivery_status IN ('sent','failed','skipped')
    )
);

CREATE INDEX IF NOT EXISTS idx_reviewers_active
ON boardroom.reviewers(is_active);

CREATE INDEX IF NOT EXISTS idx_review_notification_review_id
ON audit.review_notification_events(review_id);

CREATE INDEX IF NOT EXISTS idx_review_notification_type
ON audit.review_notification_events(notification_type);

CREATE INDEX IF NOT EXISTS idx_review_notification_status
ON audit.review_notification_events(delivery_status);

CREATE INDEX IF NOT EXISTS idx_review_notification_created_at
ON audit.review_notification_events(created_at);

CREATE OR REPLACE VIEW boardroom.reviewer_workload AS
SELECT
    r.reviewer_id,
    r.reviewer_name,
    r.display_name,
    r.telegram_chat_id,
    r.maximum_open_cases,
    COUNT(q.review_id) FILTER (
        WHERE q.review_status IN ('pending','assigned')
    )::INTEGER AS open_cases,
    COUNT(q.review_id) FILTER (
        WHERE q.priority = 'critical'
          AND q.review_status IN ('pending','assigned')
    )::INTEGER AS critical_open_cases,
    COUNT(q.review_id) FILTER (
        WHERE q.priority = 'high'
          AND q.review_status IN ('pending','assigned')
    )::INTEGER AS high_open_cases,
    (
        COUNT(q.review_id) FILTER (
            WHERE q.review_status IN ('pending','assigned')
        ) >= r.maximum_open_cases
    ) AS at_capacity
FROM boardroom.reviewers r
LEFT JOIN boardroom.review_queue q
    ON q.assigned_reviewer = r.reviewer_name
WHERE r.is_active = TRUE
GROUP BY
    r.reviewer_id,
    r.reviewer_name,
    r.display_name,
    r.telegram_chat_id,
    r.maximum_open_cases;

CREATE OR REPLACE VIEW boardroom.review_sla_status AS
SELECT
    review_id,
    request_id,
    conversation_id,
    query_text,
    priority,
    assigned_reviewer,
    review_status,
    created_at,
    EXTRACT(EPOCH FROM (NOW() - created_at)) / 60.0 AS age_minutes,
    CASE
        WHEN priority = 'critical' THEN 60
        WHEN priority = 'high' THEN 240
        ELSE 1440
    END AS default_sla_minutes,
    CASE
        WHEN EXTRACT(EPOCH FROM (NOW() - created_at)) / 60.0 >
             CASE
                WHEN priority = 'critical' THEN 60
                WHEN priority = 'high' THEN 240
                ELSE 1440
             END
        THEN TRUE
        ELSE FALSE
    END AS is_overdue
FROM boardroom.review_queue
WHERE review_status IN ('pending','assigned');

-- Example reviewer
-- INSERT INTO boardroom.reviewers (
--     reviewer_name,
--     display_name,
--     telegram_chat_id,
--     review_domains,
--     maximum_open_cases
-- )
-- VALUES (
--     'compliance_manager',
--     'Compliance Manager',
--     'REPLACE_TELEGRAM_CHAT_ID',
--     '["policies","compliance"]'::jsonb,
--     20
-- );

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema IN ('boardroom','audit')
  AND table_name IN ('reviewers','review_notification_events')
ORDER BY table_schema, table_name;
