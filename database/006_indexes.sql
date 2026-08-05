CREATE INDEX IF NOT EXISTS idx_documents_drive_file
ON knowledge.documents(drive_file_id);

CREATE INDEX IF NOT EXISTS idx_documents_status
ON knowledge.documents(status);

CREATE INDEX IF NOT EXISTS idx_documents_category
ON knowledge.documents(document_category);

CREATE INDEX IF NOT EXISTS idx_document_chunks_document
ON knowledge.document_chunks(document_id);

CREATE INDEX IF NOT EXISTS idx_document_chunks_active
ON knowledge.document_chunks(active);

CREATE INDEX IF NOT EXISTS idx_sales_date
ON boardroom.sales(sale_date);

CREATE INDEX IF NOT EXISTS idx_sales_region
ON boardroom.sales(sales_region);

CREATE INDEX IF NOT EXISTS idx_sales_product
ON boardroom.sales(product_id);

CREATE INDEX IF NOT EXISTS idx_expenses_date
ON boardroom.expenses(expense_date);

CREATE INDEX IF NOT EXISTS idx_tickets_status
ON boardroom.support_tickets(status);

CREATE INDEX IF NOT EXISTS idx_audit_conversation
ON audit.query_audit(conversation_id);

