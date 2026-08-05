CREATE TABLE IF NOT EXISTS knowledge.documents (
    document_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_name TEXT NOT NULL,
    drive_file_id TEXT UNIQUE,
    telegram_file_id TEXT,
    source_type TEXT NOT NULL,
    source_uri TEXT,
    mime_type TEXT,
    document_category TEXT,
    version TEXT,
    checksum TEXT NOT NULL,
    access_level TEXT NOT NULL DEFAULT 'internal',
    effective_date DATE,
    expiry_date DATE,
    status TEXT NOT NULL DEFAULT 'active',
    ingested_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_document_source
        CHECK (
            source_type IN (
                'google_drive',
                'telegram_upload',
                'manual_upload'
            )
        ),

    CONSTRAINT valid_document_status
        CHECK (
            status IN (
                'active',
                'draft',
                'archived',
                'superseded',
                'expired'
            )
        )
);

CREATE TABLE IF NOT EXISTS knowledge.document_chunks (
    chunk_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    document_id UUID NOT NULL
        REFERENCES knowledge.documents(document_id)
        ON DELETE CASCADE,

    chunk_index INTEGER NOT NULL,
    section_title TEXT,
    page_number INTEGER,
    chunk_text TEXT NOT NULL,
    token_count INTEGER,
    source_location TEXT,
    access_level TEXT NOT NULL DEFAULT 'internal',
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT unique_document_chunk
        UNIQUE (document_id, chunk_index),

    CONSTRAINT valid_chunk_index
        CHECK (chunk_index >= 0)
);

CREATE TABLE IF NOT EXISTS knowledge.retrieval_logs (
    retrieval_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id TEXT,
    search_query TEXT NOT NULL,
    source_filters JSONB NOT NULL DEFAULT '{}'::jsonb,
    retrieved_chunks JSONB NOT NULL DEFAULT '[]'::jsonb,
    source_count INTEGER NOT NULL DEFAULT 0,
    average_relevance NUMERIC(6,4),
    evidence_found BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

