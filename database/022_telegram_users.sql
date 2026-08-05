-- Boardroom AI v2 — Telegram File Ingestion database foundation

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS audit;

ALTER TABLE boardroom.telegram_users
ADD COLUMN IF NOT EXISTS can_upload_documents BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE boardroom.telegram_users
ADD COLUMN IF NOT EXISTS default_upload_category TEXT DEFAULT 'general';

CREATE TABLE IF NOT EXISTS audit.telegram_file_ingestion_events (
    telegram_file_ingestion_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    upload_request_id TEXT NOT NULL UNIQUE,
    telegram_user_id TEXT NOT NULL,
    chat_id TEXT NOT NULL,
    file_unique_id TEXT,
    file_name TEXT NOT NULL,
    mime_type TEXT,
    file_size BIGINT NOT NULL DEFAULT 0,
    document_category TEXT NOT NULL,
    document_version TEXT NOT NULL,
    access_level TEXT NOT NULL,
    uploaded_by TEXT,
    ingestion_status TEXT NOT NULL,
    document_id UUID,
    vector_count INTEGER NOT NULL DEFAULT 0,
    ingestion_event_id UUID,
    failure_reason TEXT,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_telegram_file_ingestion_status CHECK (
        ingestion_status IN ('indexed','ingestion_failed')
    )
);

CREATE INDEX IF NOT EXISTS idx_telegram_file_ingestion_user
ON audit.telegram_file_ingestion_events(telegram_user_id);

CREATE INDEX IF NOT EXISTS idx_telegram_file_ingestion_document
ON audit.telegram_file_ingestion_events(document_id);

CREATE INDEX IF NOT EXISTS idx_telegram_file_ingestion_status
ON audit.telegram_file_ingestion_events(ingestion_status);

CREATE INDEX IF NOT EXISTS idx_telegram_file_ingestion_created_at
ON audit.telegram_file_ingestion_events(created_at);

CREATE OR REPLACE VIEW audit.telegram_upload_performance AS
SELECT
    DATE_TRUNC('day', created_at) AS day,
    COUNT(*) AS upload_requests,
    COUNT(*) FILTER (WHERE ingestion_status = 'indexed') AS successful_uploads,
    COUNT(*) FILTER (WHERE ingestion_status = 'ingestion_failed') AS failed_uploads,
    SUM(file_size) AS total_uploaded_bytes,
    SUM(vector_count) AS total_vectors_created
FROM audit.telegram_file_ingestion_events
GROUP BY DATE_TRUNC('day', created_at)
ORDER BY day DESC;

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'audit'
  AND table_name = 'telegram_file_ingestion_events';
