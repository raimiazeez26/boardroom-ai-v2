-- Boardroom AI v2 — Source Labelling audit

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS audit.source_labelling_events (
    source_labelling_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    request_id TEXT,
    conversation_id TEXT,
    retrieval_event_id UUID,
    specialist_event_id UUID,
    verification_event_id UUID,
    labelling_retrieval_event_id UUID,
    query_text TEXT NOT NULL,
    citation_style TEXT NOT NULL,
    verified_answer TEXT NOT NULL,
    labelled_answer TEXT NOT NULL,
    citation_ids JSONB NOT NULL DEFAULT '[]'::jsonb,
    resolved_citations JSONB NOT NULL DEFAULT '[]'::jsonb,
    unresolved_citations JSONB NOT NULL DEFAULT '[]'::jsonb,
    used_source_ids JSONB NOT NULL DEFAULT '[]'::jsonb,
    sources JSONB NOT NULL DEFAULT '[]'::jsonb,
    citation_count INTEGER NOT NULL DEFAULT 0,
    source_count INTEGER NOT NULL DEFAULT 0,
    labelling_status TEXT NOT NULL,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_source_labelling_status CHECK (
        labelling_status IN ('sources_labelled','source_resolution_failed')
    ),
    CONSTRAINT valid_citation_style CHECK (
        citation_style IN ('inline_and_sources','sources_only','footnote')
    )
);

CREATE INDEX IF NOT EXISTS idx_source_labelling_request_id
ON audit.source_labelling_events(request_id);

CREATE INDEX IF NOT EXISTS idx_source_labelling_verification_event_id
ON audit.source_labelling_events(verification_event_id);

CREATE INDEX IF NOT EXISTS idx_source_labelling_status
ON audit.source_labelling_events(labelling_status);

CREATE INDEX IF NOT EXISTS idx_source_labelling_created_at
ON audit.source_labelling_events(created_at);

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema='audit'
  AND table_name='source_labelling_events';
