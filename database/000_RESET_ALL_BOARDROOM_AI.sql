-- DANGER: DESTRUCTIVE RESET FOR BOARDROOM AI v2
-- This permanently deletes all Boardroom AI data, including documents,
-- conversations, users, audit history, reviews and vectors.
-- Run only when you intentionally want a completely fresh installation.

BEGIN;

-- Remove the n8n PGVector table in public without touching unrelated public tables.
DROP TABLE IF EXISTS public.vector_documents CASCADE;

-- Drop all application schemas and everything inside them.
DROP SCHEMA IF EXISTS audit CASCADE;
DROP SCHEMA IF EXISTS boardroom CASCADE;
DROP SCHEMA IF EXISTS knowledge CASCADE;

-- The uploaded database package also contains legacy business.* tables.
DROP SCHEMA IF EXISTS business CASCADE;

COMMIT;

-- Extensions are intentionally retained because they may be used by other apps.
-- Uncomment only when this database is dedicated to Boardroom AI and you also
-- want to remove the extensions:
-- DROP EXTENSION IF EXISTS vector CASCADE;
-- DROP EXTENSION IF EXISTS pgcrypto CASCADE;

SELECT
    to_regclass('public.vector_documents') AS public_vector_table,
    EXISTS (SELECT 1 FROM information_schema.schemata WHERE schema_name = 'knowledge') AS knowledge_schema_exists,
    EXISTS (SELECT 1 FROM information_schema.schemata WHERE schema_name = 'boardroom') AS boardroom_schema_exists,
    EXISTS (SELECT 1 FROM information_schema.schemata WHERE schema_name = 'audit') AS audit_schema_exists,
    EXISTS (SELECT 1 FROM information_schema.schemata WHERE schema_name = 'business') AS business_schema_exists;
