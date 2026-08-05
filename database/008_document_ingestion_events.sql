CREATE TABLE IF NOT EXISTS audit.document_ingestion_events (
    ingestion_event_id UUID PRIMARY KEY
        DEFAULT gen_random_uuid(),

    document_id UUID,

    workflow_execution_id TEXT,

    source_type TEXT NOT NULL,

    source_reference TEXT,

    ingestion_action TEXT,

    status TEXT NOT NULL,

    stage TEXT,

    document_name TEXT,

    document_version TEXT,

    vector_count INTEGER,

    embedding_dimensions INTEGER,

    message TEXT,

    details JSONB NOT NULL DEFAULT '{}'::jsonb,

    started_at TIMESTAMPTZ,

    completed_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_ingestion_events_document_id
ON audit.document_ingestion_events(document_id);

CREATE INDEX IF NOT EXISTS idx_ingestion_events_status
ON audit.document_ingestion_events(status);

CREATE INDEX IF NOT EXISTS idx_ingestion_events_created_at
ON audit.document_ingestion_events(created_at);