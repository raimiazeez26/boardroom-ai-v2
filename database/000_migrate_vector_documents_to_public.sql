-- Boardroom AI v2 — non-destructive PGVector migration
-- Use this when knowledge.vector_documents already contains indexed vectors.
-- It creates public.vector_documents, copies only non-duplicate rows, and keeps
-- knowledge.vector_documents as a backup until you confirm all workflows work.

BEGIN;

CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE IF NOT EXISTS public.vector_documents (
    id BIGSERIAL PRIMARY KEY,
    content TEXT NOT NULL,
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    embedding VECTOR(3072) NOT NULL
);

-- Copy vectors from the old schema only when an equivalent document/chunk is
-- not already present in public. The comparison uses document ID, source ID,
-- line range and content, supporting the nested n8n metadata structure.
DO $$
BEGIN
    IF to_regclass('knowledge.vector_documents') IS NOT NULL THEN
        INSERT INTO public.vector_documents (content, metadata, embedding)
        SELECT old.content, old.metadata, old.embedding
        FROM knowledge.vector_documents AS old
        WHERE NOT EXISTS (
            SELECT 1
            FROM public.vector_documents AS current
            WHERE current.content = old.content
              AND COALESCE(
                    current.metadata ->> 'document_id',
                    current.metadata #>> '{metadata,document_id}',
                    ''
                  ) = COALESCE(
                    old.metadata ->> 'document_id',
                    old.metadata #>> '{metadata,document_id}',
                    ''
                  )
              AND COALESCE(
                    current.metadata ->> 'source_id',
                    current.metadata #>> '{metadata,source_id}',
                    ''
                  ) = COALESCE(
                    old.metadata ->> 'source_id',
                    old.metadata #>> '{metadata,source_id}',
                    ''
                  )
              AND COALESCE(current.metadata #>> '{loc,lines,from}', '')
                  = COALESCE(old.metadata #>> '{loc,lines,from}', '')
              AND COALESCE(current.metadata #>> '{loc,lines,to}', '')
                  = COALESCE(old.metadata #>> '{loc,lines,to}', '')
        );
    END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_public_vector_documents_embedding_hnsw
ON public.vector_documents
USING HNSW (embedding vector_cosine_ops);

CREATE INDEX IF NOT EXISTS idx_public_vector_documents_metadata
ON public.vector_documents
USING GIN (metadata);

CREATE INDEX IF NOT EXISTS idx_public_vector_documents_nested_document_id
ON public.vector_documents ((metadata #>> '{metadata,document_id}'));

CREATE INDEX IF NOT EXISTS idx_public_vector_documents_nested_drive_file_id
ON public.vector_documents ((metadata #>> '{metadata,drive_file_id}'));

CREATE INDEX IF NOT EXISTS idx_public_vector_documents_nested_category
ON public.vector_documents ((metadata #>> '{metadata,document_category}'));

CREATE INDEX IF NOT EXISTS idx_public_vector_documents_nested_access_level
ON public.vector_documents ((metadata #>> '{metadata,access_level}'));

CREATE INDEX IF NOT EXISTS idx_public_vector_documents_nested_status
ON public.vector_documents ((metadata #>> '{metadata,status}'));

ANALYZE public.vector_documents;

COMMIT;

SELECT
    'public.vector_documents' AS table_name,
    COUNT(*) AS vector_count,
    MIN(vector_dims(embedding)) AS minimum_dimensions,
    MAX(vector_dims(embedding)) AS maximum_dimensions
FROM public.vector_documents;
