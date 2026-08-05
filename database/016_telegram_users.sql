-- Boardroom AI v2 — Telegram Gateway database foundation

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS boardroom;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS boardroom.telegram_users (
    telegram_user_id TEXT PRIMARY KEY,
    telegram_username TEXT,
    display_name TEXT NOT NULL,
    access_level TEXT NOT NULL DEFAULT 'internal',
    default_document_category TEXT,
    default_response_style TEXT NOT NULL DEFAULT 'concise',
    default_citation_style TEXT NOT NULL DEFAULT 'sources_only',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_telegram_access_level CHECK (
        access_level IN ('public','internal','confidential','restricted')
    ),
    CONSTRAINT valid_telegram_response_style CHECK (
        default_response_style IN ('concise','detailed','executive','technical')
    ),
    CONSTRAINT valid_telegram_citation_style CHECK (
        default_citation_style IN ('inline_and_sources','sources_only','footnote')
    )
);

CREATE TABLE IF NOT EXISTS audit.telegram_gateway_events (
    telegram_gateway_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    telegram_user_id TEXT NOT NULL,
    chat_id TEXT NOT NULL,
    telegram_message_id TEXT,
    conversation_id TEXT NOT NULL,
    request_id TEXT,
    query_text TEXT NOT NULL,
    access_level TEXT NOT NULL,
    orchestration_status TEXT NOT NULL,
    orchestration_event_id UUID,
    assistant_message_id UUID,
    delivery_status TEXT NOT NULL,
    chunk_count INTEGER NOT NULL DEFAULT 0,
    sent_chunk_count INTEGER NOT NULL DEFAULT 0,
    failed_chunk_count INTEGER NOT NULL DEFAULT 0,
    sent_messages JSONB NOT NULL DEFAULT '[]'::jsonb,
    failed_messages JSONB NOT NULL DEFAULT '[]'::jsonb,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_telegram_delivery_status CHECK (
        delivery_status IN ('delivered','partially_delivered','failed')
    )
);

CREATE INDEX IF NOT EXISTS idx_telegram_users_username
ON boardroom.telegram_users(telegram_username);

CREATE INDEX IF NOT EXISTS idx_telegram_users_active
ON boardroom.telegram_users(is_active);

CREATE INDEX IF NOT EXISTS idx_telegram_gateway_user_id
ON audit.telegram_gateway_events(telegram_user_id);

CREATE INDEX IF NOT EXISTS idx_telegram_gateway_conversation_id
ON audit.telegram_gateway_events(conversation_id);

CREATE INDEX IF NOT EXISTS idx_telegram_gateway_request_id
ON audit.telegram_gateway_events(request_id);

CREATE INDEX IF NOT EXISTS idx_telegram_gateway_delivery_status
ON audit.telegram_gateway_events(delivery_status);

CREATE INDEX IF NOT EXISTS idx_telegram_gateway_created_at
ON audit.telegram_gateway_events(created_at);

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema IN ('boardroom','audit')
  AND table_name IN ('telegram_users','telegram_gateway_events')
ORDER BY table_schema, table_name;
