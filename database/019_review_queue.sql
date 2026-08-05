-- Boardroom AI v2 — Human Review Queue database foundation

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS boardroom;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS boardroom.review_queue (
    review_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    request_id TEXT NOT NULL UNIQUE,
    conversation_id TEXT NOT NULL,
    user_id TEXT,
    channel TEXT NOT NULL DEFAULT 'internal',
    query_text TEXT NOT NULL,
    candidate_answer TEXT NOT NULL DEFAULT '',
    corrected_answer TEXT,
    final_answer TEXT,
    review_reason TEXT NOT NULL,
    priority TEXT NOT NULL DEFAULT 'normal',
    assigned_reviewer TEXT,
    reviewer_name TEXT,
    reviewer_notes TEXT,
    source_event_id UUID,
    source_event_type TEXT,
    review_status TEXT NOT NULL DEFAULT 'pending',
    assigned_at TIMESTAMPTZ,
    reviewed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_review_priority CHECK (
        priority IN ('low','normal','high','critical')
    ),
    CONSTRAINT valid_review_status CHECK (
        review_status IN (
            'pending',
            'assigned',
            'approved',
            'corrected',
            'rejected'
        )
    )
);

CREATE TABLE IF NOT EXISTS audit.human_review_events (
    human_review_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    review_id UUID NOT NULL,
    request_id TEXT NOT NULL,
    conversation_id TEXT NOT NULL,
    reviewer_action TEXT NOT NULL,
    review_status TEXT NOT NULL,
    reviewer_name TEXT,
    reviewer_notes TEXT,
    priority TEXT NOT NULL,
    candidate_answer TEXT NOT NULL DEFAULT '',
    final_answer TEXT NOT NULL DEFAULT '',
    release_status TEXT NOT NULL,
    released_message_id UUID,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_human_review_case
        FOREIGN KEY (review_id)
        REFERENCES boardroom.review_queue(review_id)
        ON DELETE CASCADE,
    CONSTRAINT valid_reviewer_action CHECK (
        reviewer_action IN (
            'create',
            'assign',
            'approve',
            'correct',
            'reject',
            'reopen'
        )
    ),
    CONSTRAINT valid_release_status CHECK (
        release_status IN ('released','not_released')
    )
);

CREATE INDEX IF NOT EXISTS idx_review_queue_status
ON boardroom.review_queue(review_status);

CREATE INDEX IF NOT EXISTS idx_review_queue_priority
ON boardroom.review_queue(priority);

CREATE INDEX IF NOT EXISTS idx_review_queue_assigned_reviewer
ON boardroom.review_queue(assigned_reviewer);

CREATE INDEX IF NOT EXISTS idx_review_queue_created_at
ON boardroom.review_queue(created_at);

CREATE INDEX IF NOT EXISTS idx_human_review_request_id
ON audit.human_review_events(request_id);

CREATE INDEX IF NOT EXISTS idx_human_review_review_id
ON audit.human_review_events(review_id);

CREATE INDEX IF NOT EXISTS idx_human_review_created_at
ON audit.human_review_events(created_at);

CREATE OR REPLACE VIEW boardroom.pending_review_queue AS
SELECT
    review_id,
    request_id,
    conversation_id,
    user_id,
    channel,
    query_text,
    candidate_answer,
    review_reason,
    priority,
    assigned_reviewer,
    review_status,
    created_at,
    updated_at
FROM boardroom.review_queue
WHERE review_status IN ('pending','assigned')
ORDER BY
    CASE priority
        WHEN 'critical' THEN 1
        WHEN 'high' THEN 2
        WHEN 'normal' THEN 3
        WHEN 'low' THEN 4
        ELSE 5
    END,
    created_at ASC;

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema IN ('boardroom','audit')
  AND table_name IN ('review_queue','human_review_events')
ORDER BY table_schema, table_name;
