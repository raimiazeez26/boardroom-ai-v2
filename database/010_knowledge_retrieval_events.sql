-- Boardroom AI v2 — Knowledge Retrieval audit foundation

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS audit.knowledge_retrieval_events (
    retrieval_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    request_id TEXT,
    conversation_id TEXT,
    query_text TEXT NOT NULL,
    requested_access_level TEXT NOT NULL,
    requested_document_category TEXT,
    requested_top_k INTEGER NOT NULL DEFAULT 8,
    minimum_score DOUBLE PRECISION NOT NULL DEFAULT 0,
    retrieval_status TEXT NOT NULL,
    evidence_count INTEGER NOT NULL DEFAULT 0,
    source_count INTEGER NOT NULL DEFAULT 0,
    source_registry JSONB NOT NULL DEFAULT '[]'::jsonb,
    evidence_summary JSONB NOT NULL DEFAULT '[]'::jsonb,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_retrieval_events_request_id
ON audit.knowledge_retrieval_events(request_id);

CREATE INDEX IF NOT EXISTS idx_retrieval_events_conversation_id
ON audit.knowledge_retrieval_events(conversation_id);

CREATE INDEX IF NOT EXISTS idx_retrieval_events_status
ON audit.knowledge_retrieval_events(retrieval_status);

CREATE INDEX IF NOT EXISTS idx_retrieval_events_created_at
ON audit.knowledge_retrieval_events(created_at);

-- Registry indexes used during candidate verification
CREATE INDEX IF NOT EXISTS idx_documents_active_id
ON knowledge.documents(document_id)
WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_documents_active_category_access
ON knowledge.documents(document_category, access_level)
WHERE status = 'active';

SELECT
    table_schema,
    table_name
FROM information_schema.tables
WHERE table_schema = 'audit'
  AND table_name = 'knowledge_retrieval_events';
