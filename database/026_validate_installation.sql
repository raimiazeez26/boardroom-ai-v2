-- Boardroom AI v2 — installation validation

SELECT
    table_schema,
    table_name
FROM information_schema.tables
WHERE table_schema IN ('public','knowledge','boardroom','audit','business')
  AND (
      table_schema <> 'public'
      OR table_name = 'vector_documents'
  )
ORDER BY table_schema, table_name;

SELECT
    COUNT(*) AS vector_count,
    COUNT(*) FILTER (WHERE content IS NOT NULL AND BTRIM(content) <> '') AS vectors_with_content,
    COUNT(*) FILTER (WHERE embedding IS NOT NULL) AS vectors_with_embeddings,
    MIN(vector_dims(embedding)) AS minimum_dimensions,
    MAX(vector_dims(embedding)) AS maximum_dimensions
FROM public.vector_documents;

SELECT
    id,
    LEFT(content, 160) AS content_preview,
    COALESCE(
        metadata ->> 'document_id',
        metadata #>> '{metadata,document_id}'
    ) AS document_id,
    COALESCE(
        metadata ->> 'document_name',
        metadata #>> '{metadata,document_name}'
    ) AS document_name,
    COALESCE(
        metadata ->> 'document_category',
        metadata #>> '{metadata,document_category}'
    ) AS document_category,
    COALESCE(
        metadata ->> 'access_level',
        metadata #>> '{metadata,access_level}'
    ) AS access_level,
    vector_dims(embedding) AS dimensions
FROM public.vector_documents
ORDER BY id DESC
LIMIT 20;
