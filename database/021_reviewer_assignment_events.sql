-- Boardroom AI v2 — Automatic Reviewer Assignment database foundation

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS audit.reviewer_assignment_events (
    reviewer_assignment_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    review_id UUID NOT NULL,
    request_id TEXT NOT NULL,
    conversation_id TEXT,
    priority TEXT NOT NULL,
    inferred_domain TEXT,
    reviewer_id UUID NOT NULL,
    reviewer_name TEXT NOT NULL,
    match_type TEXT NOT NULL,
    assignment_score DOUBLE PRECISION NOT NULL DEFAULT 0,
    open_cases_before INTEGER NOT NULL DEFAULT 0,
    open_cases_after INTEGER NOT NULL DEFAULT 0,
    maximum_open_cases INTEGER NOT NULL DEFAULT 0,
    assignment_success BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_assignment_review
        FOREIGN KEY (review_id)
        REFERENCES boardroom.review_queue(review_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_assignment_reviewer
        FOREIGN KEY (reviewer_id)
        REFERENCES boardroom.reviewers(reviewer_id)
        ON DELETE RESTRICT,
    CONSTRAINT valid_assignment_match_type CHECK (
        match_type IN ('exact_domain','generalist')
    )
);

CREATE TABLE IF NOT EXISTS audit.reviewer_assignment_runs (
    reviewer_assignment_run_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    status TEXT NOT NULL,
    cases_processed INTEGER NOT NULL DEFAULT 0,
    reviewers_considered INTEGER NOT NULL DEFAULT 0,
    assigned_count INTEGER NOT NULL DEFAULT 0,
    failed_assignment_count INTEGER NOT NULL DEFAULT 0,
    unassigned_count INTEGER NOT NULL DEFAULT 0,
    unassigned_cases JSONB NOT NULL DEFAULT '[]'::jsonb,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_assignment_run_status CHECK (
        status IN ('completed','completed_with_unassigned')
    )
);

CREATE INDEX IF NOT EXISTS idx_reviewer_assignment_review_id
ON audit.reviewer_assignment_events(review_id);

CREATE INDEX IF NOT EXISTS idx_reviewer_assignment_reviewer_id
ON audit.reviewer_assignment_events(reviewer_id);

CREATE INDEX IF NOT EXISTS idx_reviewer_assignment_created_at
ON audit.reviewer_assignment_events(created_at);

CREATE INDEX IF NOT EXISTS idx_reviewer_assignment_runs_created_at
ON audit.reviewer_assignment_runs(created_at);

CREATE OR REPLACE VIEW boardroom.assignment_candidates AS
SELECT
    rq.review_id,
    rq.request_id,
    rq.conversation_id,
    rq.query_text,
    rq.review_reason,
    rq.priority,
    rq.source_event_type,
    rq.created_at,
    COALESCE(
        NULLIF(rq.source_event_type, ''),
        NULLIF(rq.channel, ''),
        'general'
    ) AS inferred_domain
FROM boardroom.review_queue rq
WHERE rq.review_status = 'pending'
  AND COALESCE(rq.assigned_reviewer,'') = ''
ORDER BY
    CASE rq.priority
        WHEN 'critical' THEN 1
        WHEN 'high' THEN 2
        WHEN 'normal' THEN 3
        WHEN 'low' THEN 4
        ELSE 5
    END,
    rq.created_at ASC;

CREATE OR REPLACE VIEW boardroom.reviewer_assignment_performance AS
SELECT
    reviewer_id,
    reviewer_name,
    COUNT(*) AS total_assignments,
    COUNT(*) FILTER (WHERE assignment_success = TRUE) AS successful_assignments,
    AVG(assignment_score) AS average_assignment_score,
    AVG(open_cases_before) AS average_open_cases_before,
    MAX(created_at) AS last_assignment_at
FROM audit.reviewer_assignment_events
GROUP BY reviewer_id, reviewer_name;

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'audit'
  AND table_name IN (
      'reviewer_assignment_events',
      'reviewer_assignment_runs'
  )
ORDER BY table_name;
