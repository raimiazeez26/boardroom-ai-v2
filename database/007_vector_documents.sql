-- 007_vector_documents.sql
-- Boardroom AI v2
--
-- Gemini embedding model: models/gemini-embedding-001
-- Embedding dimensions: 3072
--
-- IMPORTANT:
-- pgvector can store VECTOR(3072), but an HNSW index on the `vector`
-- type cannot exceed 2000 dimensions. Therefore this migration creates
-- the table and metadata indexes only. Retrieval will use an exact
-- sequential vector search, which is appropriate for initial testing
-- and small-to-medium knowledge bases.

CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE IF NOT EXISTS public.vector_documents (
    id BIGSERIAL PRIMARY KEY,
    content TEXT NOT NULL,
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    embedding VECTOR(3072) NOT NULL
);

-- General metadata index
CREATE INDEX IF NOT EXISTS idx_vector_documents_metadata_gin
ON public.vector_documents
USING GIN (metadata);

-- Common nested metadata paths produced by n8n's Default Data Loader
CREATE INDEX IF NOT EXISTS idx_vector_documents_document_id
ON public.vector_documents (
    COALESCE(
        metadata ->> 'document_id',
        metadata #>> '{metadata,document_id}'
    )
);

CREATE INDEX IF NOT EXISTS idx_vector_documents_drive_file_id
ON public.vector_documents (
    COALESCE(
        metadata ->> 'drive_file_id',
        metadata #>> '{metadata,drive_file_id}'
    )
);

CREATE INDEX IF NOT EXISTS idx_vector_documents_category
ON public.vector_documents (
    COALESCE(
        metadata ->> 'document_category',
        metadata #>> '{metadata,document_category}'
    )
);

CREATE INDEX IF NOT EXISTS idx_vector_documents_access_level
ON public.vector_documents (
    COALESCE(
        metadata ->> 'access_level',
        metadata #>> '{metadata,access_level}'
    )
);

CREATE INDEX IF NOT EXISTS idx_vector_documents_status
ON public.vector_documents (
    COALESCE(
        metadata ->> 'status',
        metadata #>> '{metadata,status}'
    )
);

COMMENT ON TABLE public.vector_documents IS
'PGVector storage for Boardroom AI v2. Uses 3072-dimensional Gemini embeddings. No HNSW index because pgvector vector HNSW indexes support at most 2000 dimensions.';

COMMENT ON COLUMN public.vector_documents.content IS
'Document passage or chunk text loaded by n8n.';

COMMENT ON COLUMN public.vector_documents.metadata IS
'Document and chunk metadata. n8n may store custom fields under metadata.metadata.';

COMMENT ON COLUMN public.vector_documents.embedding IS
'Gemini text embedding with 3072 dimensions.';

-- Installation verification
SELECT
    table_schema,
    table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name = 'vector_documents';

SELECT
    column_name,
    data_type,
    udt_name
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'vector_documents'
ORDER BY ordinal_position;