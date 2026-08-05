-- Boardroom AI v2 schema foundation
-- NOTE: n8n's installed Postgres PGVector Store node resolves unqualified
-- table names through PostgreSQL's default search path and does not expose
-- a schema selector in Get Many mode. The vector store therefore lives in
-- public.vector_documents. Application tables remain separated below.

CREATE SCHEMA IF NOT EXISTS boardroom;
CREATE SCHEMA IF NOT EXISTS knowledge;
CREATE SCHEMA IF NOT EXISTS audit;

-- public is a built-in PostgreSQL schema and normally already exists.
CREATE SCHEMA IF NOT EXISTS public;
