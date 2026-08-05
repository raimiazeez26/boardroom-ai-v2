-- Boardroom AI v2 — Executive Editor database foundation

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS audit.executive_editor_events (
    executive_editor_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    request_id TEXT,
    conversation_id TEXT,
    query_text TEXT NOT NULL,
    original_answer TEXT NOT NULL,
    edited_answer TEXT NOT NULL,
    editor_status TEXT NOT NULL,
    editor_summary TEXT,
    citations JSONB NOT NULL DEFAULT '[]'::jsonb,
    source_count INTEGER NOT NULL DEFAULT 0,
    word_count INTEGER NOT NULL DEFAULT 0,
    retrieval_event_id UUID,
    specialist_event_id UUID,
    verification_event_id UUID,
    source_labelling_event_id UUID,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_editor_status CHECK (
        editor_status IN ('editor_approved','editor_rejected')
    )
);

CREATE INDEX IF NOT EXISTS idx_executive_editor_request_id
ON audit.executive_editor_events(request_id);

CREATE INDEX IF NOT EXISTS idx_executive_editor_status
ON audit.executive_editor_events(editor_status);

CREATE INDEX IF NOT EXISTS idx_executive_editor_created_at
ON audit.executive_editor_events(created_at);

CREATE OR REPLACE VIEW audit.executive_editor_performance AS
SELECT
    DATE_TRUNC('day', created_at) AS day,
    COUNT(*) AS editing_requests,
    COUNT(*) FILTER (WHERE editor_status = 'editor_approved') AS approved_edits,
    COUNT(*) FILTER (WHERE editor_status = 'editor_rejected') AS rejected_edits,
    AVG(word_count) AS average_word_count
FROM audit.executive_editor_events
GROUP BY DATE_TRUNC('day', created_at)
ORDER BY day DESC;

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'audit'
  AND table_name = 'executive_editor_events';
