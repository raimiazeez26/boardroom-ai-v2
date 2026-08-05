-- Boardroom AI v2 — Evidence Verification audit

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS audit.evidence_verification_events (
    verification_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    request_id TEXT,
    conversation_id TEXT,
    retrieval_event_id UUID,
    specialist_event_id UUID,
    verification_retrieval_event_id UUID,
    query_text TEXT NOT NULL,
    agent_name TEXT NOT NULL,
    original_answer TEXT NOT NULL,
    approved_answer TEXT NOT NULL DEFAULT '',
    verdict TEXT NOT NULL,
    verification_score DOUBLE PRECISION NOT NULL DEFAULT 0,
    claim_checks JSONB NOT NULL DEFAULT '[]'::jsonb,
    invalid_citations JSONB NOT NULL DEFAULT '[]'::jsonb,
    unsupported_claims JSONB NOT NULL DEFAULT '[]'::jsonb,
    contradictions JSONB NOT NULL DEFAULT '[]'::jsonb,
    known_data_gaps JSONB NOT NULL DEFAULT '[]'::jsonb,
    requires_human_review BOOLEAN NOT NULL DEFAULT FALSE,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_verification_verdict CHECK (
        verdict IN ('approved','approved_with_corrections','review_required','rejected')
    )
);

CREATE INDEX IF NOT EXISTS idx_verification_events_request_id
ON audit.evidence_verification_events(request_id);

CREATE INDEX IF NOT EXISTS idx_verification_events_specialist_event_id
ON audit.evidence_verification_events(specialist_event_id);

CREATE INDEX IF NOT EXISTS idx_verification_events_verdict
ON audit.evidence_verification_events(verdict);

CREATE INDEX IF NOT EXISTS idx_verification_events_created_at
ON audit.evidence_verification_events(created_at);

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema='audit'
  AND table_name='evidence_verification_events';
