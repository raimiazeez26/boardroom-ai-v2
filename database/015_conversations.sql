-- Boardroom AI v2 — Orchestrator database foundation

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS boardroom;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS boardroom.conversations (
    conversation_id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    user_name TEXT NOT NULL,
    channel TEXT NOT NULL,
    access_level TEXT NOT NULL DEFAULT 'internal',
    status TEXT NOT NULL DEFAULT 'active',
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    closed_at TIMESTAMPTZ,
    CONSTRAINT valid_conversation_channel CHECK (
        channel IN ('api','telegram','web','internal')
    ),
    CONSTRAINT valid_conversation_status CHECK (
        status IN ('active','closed','archived')
    )
);

CREATE TABLE IF NOT EXISTS boardroom.messages (
    message_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id TEXT NOT NULL,
    request_id TEXT,
    sender_type TEXT NOT NULL,
    sender_name TEXT NOT NULL,
    channel TEXT NOT NULL,
    message_text TEXT NOT NULL,
    message_status TEXT NOT NULL,
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_messages_conversation
        FOREIGN KEY (conversation_id)
        REFERENCES boardroom.conversations(conversation_id)
        ON DELETE CASCADE,
    CONSTRAINT valid_sender_type CHECK (
        sender_type IN ('user','assistant','system')
    ),
    CONSTRAINT valid_message_status CHECK (
        message_status IN ('received','delivered','review_required','failed')
    )
);

CREATE TABLE IF NOT EXISTS audit.orchestration_events (
    orchestration_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    conversation_id TEXT NOT NULL,
    request_id TEXT,
    user_id TEXT NOT NULL,
    channel TEXT NOT NULL,
    query_text TEXT NOT NULL,
    orchestration_status TEXT NOT NULL,
    response_text TEXT NOT NULL,
    source_count INTEGER NOT NULL DEFAULT 0,
    citation_count INTEGER NOT NULL DEFAULT 0,
    verification_score DOUBLE PRECISION NOT NULL DEFAULT 0,
    requires_human_review BOOLEAN NOT NULL DEFAULT FALSE,
    retrieval_event_id UUID,
    specialist_event_id UUID,
    verification_event_id UUID,
    source_labelling_event_id UUID,
    failure_stage TEXT,
    failure_reason TEXT,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_conversations_user_id
ON boardroom.conversations(user_id);

CREATE INDEX IF NOT EXISTS idx_conversations_updated_at
ON boardroom.conversations(updated_at);

CREATE INDEX IF NOT EXISTS idx_messages_conversation_id
ON boardroom.messages(conversation_id);

CREATE INDEX IF NOT EXISTS idx_messages_request_id
ON boardroom.messages(request_id);

CREATE INDEX IF NOT EXISTS idx_messages_created_at
ON boardroom.messages(created_at);

CREATE INDEX IF NOT EXISTS idx_orchestration_conversation_id
ON audit.orchestration_events(conversation_id);

CREATE INDEX IF NOT EXISTS idx_orchestration_request_id
ON audit.orchestration_events(request_id);

CREATE INDEX IF NOT EXISTS idx_orchestration_status
ON audit.orchestration_events(orchestration_status);

CREATE INDEX IF NOT EXISTS idx_orchestration_created_at
ON audit.orchestration_events(created_at);

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema IN ('boardroom','audit')
  AND table_name IN ('conversations','messages','orchestration_events')
ORDER BY table_schema, table_name;
