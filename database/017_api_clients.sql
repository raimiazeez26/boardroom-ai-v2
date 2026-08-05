-- Boardroom AI v2 — Web/API Gateway database foundation

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS boardroom;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS boardroom.api_clients (
    api_client_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    client_name TEXT NOT NULL UNIQUE,
    api_key_hash TEXT NOT NULL UNIQUE,
    access_level TEXT NOT NULL DEFAULT 'internal',
    default_document_category TEXT,
    default_response_style TEXT NOT NULL DEFAULT 'concise',
    default_citation_style TEXT NOT NULL DEFAULT 'inline_and_sources',
    rate_limit_per_hour INTEGER NOT NULL DEFAULT 60,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    expires_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_api_access_level CHECK (
        access_level IN ('public','internal','confidential','restricted')
    ),
    CONSTRAINT valid_api_response_style CHECK (
        default_response_style IN ('concise','detailed','executive','technical')
    ),
    CONSTRAINT valid_api_citation_style CHECK (
        default_citation_style IN ('inline_and_sources','sources_only','footnote')
    ),
    CONSTRAINT positive_api_rate_limit CHECK (
        rate_limit_per_hour > 0
    )
);

CREATE TABLE IF NOT EXISTS audit.api_gateway_events (
    api_gateway_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    api_client_id UUID,
    client_name TEXT,
    conversation_id TEXT,
    request_id TEXT,
    query_text TEXT,
    client_ip TEXT,
    user_agent TEXT,
    origin TEXT,
    http_status INTEGER NOT NULL,
    gateway_status TEXT NOT NULL,
    success BOOLEAN NOT NULL DEFAULT FALSE,
    source_count INTEGER NOT NULL DEFAULT 0,
    citation_count INTEGER NOT NULL DEFAULT 0,
    verification_score DOUBLE PRECISION NOT NULL DEFAULT 0,
    requires_human_review BOOLEAN NOT NULL DEFAULT FALSE,
    orchestration_event_id UUID,
    assistant_message_id UUID,
    response_summary JSONB NOT NULL DEFAULT '{}'::jsonb,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_api_gateway_client
        FOREIGN KEY (api_client_id)
        REFERENCES boardroom.api_clients(api_client_id)
        ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_api_clients_active
ON boardroom.api_clients(is_active);

CREATE INDEX IF NOT EXISTS idx_api_clients_key_hash
ON boardroom.api_clients(api_key_hash);

CREATE INDEX IF NOT EXISTS idx_api_gateway_client_id
ON audit.api_gateway_events(api_client_id);

CREATE INDEX IF NOT EXISTS idx_api_gateway_request_id
ON audit.api_gateway_events(request_id);

CREATE INDEX IF NOT EXISTS idx_api_gateway_status
ON audit.api_gateway_events(gateway_status);

CREATE INDEX IF NOT EXISTS idx_api_gateway_created_at
ON audit.api_gateway_events(created_at);

-- Example API client.
-- Replace the plain-text key before running this statement.
-- Save the plain-text key securely: only its hash is stored.

-- INSERT INTO boardroom.api_clients (
--     client_name,
--     api_key_hash,
--     access_level,
--     default_response_style,
--     default_citation_style,
--     rate_limit_per_hour
-- )
-- VALUES (
--     'Boardroom Demo Web App',
--     encode(digest('REPLACE_WITH_A_LONG_RANDOM_API_KEY', 'sha256'), 'hex'),
--     'internal',
--     'concise',
--     'inline_and_sources',
--     60
-- );

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema IN ('boardroom','audit')
  AND table_name IN ('api_clients','api_gateway_events')
ORDER BY table_schema, table_name;
