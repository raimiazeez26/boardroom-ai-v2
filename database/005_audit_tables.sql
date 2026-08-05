CREATE TABLE IF NOT EXISTS audit.query_audit (
    query_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id TEXT,
    telegram_user_id TEXT,
    original_question TEXT NOT NULL,
    query_type TEXT NOT NULL,
    sources_requested JSONB NOT NULL DEFAULT '[]'::jsonb,
    sources_used JSONB NOT NULL DEFAULT '[]'::jsonb,
    query_template TEXT,
    query_parameters JSONB NOT NULL DEFAULT '{}'::jsonb,
    database_results JSONB,
    document_chunks_used JSONB NOT NULL DEFAULT '[]'::jsonb,
    evidence_confidence NUMERIC(5,2),
    response_status TEXT,
    data_gaps JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS audit.evidence_claims (
    claim_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id TEXT NOT NULL,
    claim_text TEXT NOT NULL,
    claim_type TEXT NOT NULL,
    source_ids JSONB NOT NULL DEFAULT '[]'::jsonb,
    verification_status TEXT NOT NULL,
    correction TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_claim_type
        CHECK (
            claim_type IN (
                'verified_fact',
                'interpretation',
                'assumption',
                'recommendation'
            )
        ),

    CONSTRAINT valid_verification_status
        CHECK (
            verification_status IN (
                'verified',
                'unsupported',
                'corrected',
                'conflicting',
                'not_applicable'
            )
        )
);

CREATE TABLE IF NOT EXISTS audit.source_registry (
    source_id TEXT PRIMARY KEY,
    conversation_id TEXT NOT NULL,
    source_type TEXT NOT NULL,
    source_name TEXT NOT NULL,
    source_location TEXT,
    source_metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

