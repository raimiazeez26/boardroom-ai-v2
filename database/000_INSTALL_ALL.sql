-- Boardroom AI v2 — full fresh installation runner
-- Run from inside this database folder with psql:
--   psql "$DATABASE_URL" -f 000_INSTALL_ALL.sql
-- GUI SQL editors normally do not support \i; in that case execute files
-- 001 through 025 in filename order.

\set ON_ERROR_STOP on

\i 001_extensions.sql
\i 002_schemas.sql
\i 003_knowledge_tables.sql
\i 004_business_tables.sql
\i 005_audit_tables.sql
\i 006_indexes.sql
\i 007_vector_documents.sql
\i 008_document_ingestion_events.sql
\i 009_drive_sync_events.sql
\i 010_knowledge_retrieval_events.sql
\i 011_business_customers.sql
\i 012_specialist_agent_event.sql
\i 013_evidence_verification_events.sql
\i 014_source_labelling_events.sql
\i 015_conversations.sql
\i 016_telegram_users.sql
\i 017_api_clients.sql
\i 018_system_health_events.sql
\i 019_review_queue.sql
\i 020_reviewers.sql
\i 021_reviewer_assignment_events.sql
\i 022_telegram_users.sql
\i 023_executive_editor_events.sql
\i 024_consolidated_event_ledger.sql
\i 025_production_hardening_test_events.sql

\echo 'Boardroom AI v2 database installation complete.'
