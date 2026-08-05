# Boardroom AI v2 — Heroku PostgreSQL Setup for Codex

## Project Context

Boardroom AI is a Telegram-based multi-agent business advisory system built with:

- n8n
- Google Gemini
- Telegram Bot API
- Google Sheets
- Heroku

The existing Boardroom AI v1 workflows are already working and must remain untouched:

```text
Boardroom AI — Telegram Orchestrator
Boardroom AI — Specialist Agent
```

Boardroom AI v2 will extend v1 with grounded data retrieval and evidence verification.

The v2 system will eventually support:

- Structured business data stored in PostgreSQL
- Document metadata and chunks
- PGVector embeddings
- Google Drive document ingestion
- Telegram file uploads
- Retrieval-augmented generation
- Query audit logs
- Evidence and citation tracking
- Anti-hallucination verification

This task covers only the initial PostgreSQL setup required for Boardroom AI v2.

The PostgreSQL database will be hosted using the Heroku Postgres add-on attached to the existing Heroku app that hosts n8n.

The database must support both ordinary relational tables and PGVector.

---

# Objective

Implement a repeatable Python-based database setup system that:

1. Connects to Heroku Postgres using `DATABASE_URL`.
2. Enables the required PostgreSQL extensions.
3. Creates the Boardroom AI v2 schemas.
4. Creates knowledge-base tables.
5. Creates structured business-data tables.
6. Creates audit and verification tables.
7. Creates useful indexes.
8. Tracks completed migrations.
9. Skips migrations that have already run.
10. Verifies that the database setup completed successfully.
11. Works both:
    - from a local Windows development machine;
    - from a Heroku one-off dyno.

The implementation must not alter or remove any existing n8n tables.

---

# Heroku Setup Context

The user will manually provision Heroku Postgres from the Heroku dashboard:

```text
Heroku Dashboard
→ Select the n8n app
→ Resources
→ Add-ons
→ Heroku Postgres
```

Heroku will add a config variable:

```text
DATABASE_URL
```

Locally, this value will be stored in:

```text
.env
```

On Heroku, the setup script must read it directly from the application environment.

Do not hard-code database credentials.

Do not print the full connection string or password in logs.

---

# Required Project Structure

Create or update the repository to include:

```text
boardroom-ai/
├── scripts/
│   ├── setup_database.py
│   └── check_database.py
│
├── database/
│   ├── 001_extensions.sql
│   ├── 002_schemas.sql
│   ├── 003_knowledge_tables.sql
│   ├── 004_business_tables.sql
│   ├── 005_audit_tables.sql
│   └── 006_indexes.sql
│
├── requirements.txt
├── .env.example
└── .gitignore
```

Do not create or commit a real `.env` file.

---

# Python Dependencies

Add these dependencies to `requirements.txt`:

```text
psycopg[binary]>=3.2,<4
python-dotenv>=1.0,<2
```

Do not remove existing dependencies from `requirements.txt`.

---

# Environment Variables

Create or update `.env.example`:

```env
DATABASE_URL=
```

Update `.gitignore` to include:

```gitignore
.env
.env.*
!.env.example
```

The implementation must load `DATABASE_URL` from the environment.

When running locally, `python-dotenv` may load it from `.env`.

When running on Heroku, use the Heroku-provided config variable.

The script must also support Heroku URLs beginning with `postgres://` and normalize them to `postgresql://` before connecting if required.

---

# SQL Migration 001 — Extensions

Create `database/001_extensions.sql`:

```sql
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS pgcrypto;
```

Purpose:

- `vector` enables PGVector.
- `pgcrypto` provides `gen_random_uuid()`.

---

# SQL Migration 002 — Schemas

Create `database/002_schemas.sql`:

```sql
CREATE SCHEMA IF NOT EXISTS boardroom;
CREATE SCHEMA IF NOT EXISTS knowledge;
CREATE SCHEMA IF NOT EXISTS audit;
```

Schema responsibilities:

```text
boardroom → structured business data
knowledge → documents, chunks and retrieval logs
audit     → query and evidence verification records
```

---

# SQL Migration 003 — Knowledge Tables

Create `database/003_knowledge_tables.sql`.

## Documents

```sql
CREATE TABLE IF NOT EXISTS knowledge.documents (
    document_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_name TEXT NOT NULL,
    drive_file_id TEXT UNIQUE,
    telegram_file_id TEXT,
    source_type TEXT NOT NULL,
    source_uri TEXT,
    mime_type TEXT,
    document_category TEXT,
    version TEXT,
    checksum TEXT NOT NULL,
    access_level TEXT NOT NULL DEFAULT 'internal',
    effective_date DATE,
    expiry_date DATE,
    status TEXT NOT NULL DEFAULT 'active',
    ingested_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_document_source
        CHECK (
            source_type IN (
                'google_drive',
                'telegram_upload',
                'manual_upload'
            )
        ),

    CONSTRAINT valid_document_status
        CHECK (
            status IN (
                'active',
                'draft',
                'archived',
                'superseded',
                'expired'
            )
        )
);
```

## Document Chunks

Do not add an embedding vector column yet. The vector dimension will be added only after the embedding model is selected.

```sql
CREATE TABLE IF NOT EXISTS knowledge.document_chunks (
    chunk_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    document_id UUID NOT NULL
        REFERENCES knowledge.documents(document_id)
        ON DELETE CASCADE,

    chunk_index INTEGER NOT NULL,
    section_title TEXT,
    page_number INTEGER,
    chunk_text TEXT NOT NULL,
    token_count INTEGER,
    source_location TEXT,
    access_level TEXT NOT NULL DEFAULT 'internal',
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT unique_document_chunk
        UNIQUE (document_id, chunk_index),

    CONSTRAINT valid_chunk_index
        CHECK (chunk_index >= 0)
);
```

The embedding column will later be added using a separate migration similar to:

```sql
ALTER TABLE knowledge.document_chunks
ADD COLUMN embedding VECTOR(768);
```

Do not execute this example until the selected embedding model's exact output dimension is confirmed.

## Retrieval Logs

```sql
CREATE TABLE IF NOT EXISTS knowledge.retrieval_logs (
    retrieval_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id TEXT,
    search_query TEXT NOT NULL,
    source_filters JSONB NOT NULL DEFAULT '{}'::jsonb,
    retrieved_chunks JSONB NOT NULL DEFAULT '[]'::jsonb,
    source_count INTEGER NOT NULL DEFAULT 0,
    average_relevance NUMERIC(6,4),
    evidence_found BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

---

# SQL Migration 004 — Structured Business Tables

Create `database/004_business_tables.sql`.

## Customers

```sql
CREATE TABLE IF NOT EXISTS boardroom.customers (
    customer_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_name TEXT NOT NULL,
    industry TEXT,
    region TEXT,
    customer_segment TEXT,
    account_status TEXT NOT NULL DEFAULT 'active',
    joined_at DATE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

## Products

```sql
CREATE TABLE IF NOT EXISTS boardroom.products (
    product_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_name TEXT NOT NULL,
    category TEXT,
    unit_price NUMERIC(14,2),
    unit_cost NUMERIC(14,2),
    current_stock INTEGER NOT NULL DEFAULT 0,
    reorder_level INTEGER NOT NULL DEFAULT 0,
    status TEXT NOT NULL DEFAULT 'active',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_product_price
        CHECK (
            unit_price IS NULL
            OR unit_price >= 0
        ),

    CONSTRAINT valid_product_cost
        CHECK (
            unit_cost IS NULL
            OR unit_cost >= 0
        ),

    CONSTRAINT valid_stock
        CHECK (current_stock >= 0),

    CONSTRAINT valid_reorder_level
        CHECK (reorder_level >= 0)
);
```

## Sales

```sql
CREATE TABLE IF NOT EXISTS boardroom.sales (
    sale_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    customer_id UUID
        REFERENCES boardroom.customers(customer_id),

    product_id UUID
        REFERENCES boardroom.products(product_id),

    sale_date DATE NOT NULL,
    quantity INTEGER NOT NULL,
    unit_price NUMERIC(14,2) NOT NULL,
    discount_amount NUMERIC(14,2) NOT NULL DEFAULT 0,
    total_amount NUMERIC(14,2) NOT NULL,
    currency CHAR(3) NOT NULL DEFAULT 'NGN',
    sales_region TEXT,
    salesperson TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_sale_quantity
        CHECK (quantity > 0),

    CONSTRAINT valid_sale_price
        CHECK (unit_price >= 0),

    CONSTRAINT valid_discount
        CHECK (discount_amount >= 0),

    CONSTRAINT valid_total
        CHECK (total_amount >= 0)
);
```

## Expenses

```sql
CREATE TABLE IF NOT EXISTS boardroom.expenses (
    expense_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    expense_date DATE NOT NULL,
    category TEXT NOT NULL,
    department TEXT,
    amount NUMERIC(14,2) NOT NULL,
    currency CHAR(3) NOT NULL DEFAULT 'NGN',
    description TEXT,
    approved_by TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_expense_amount
        CHECK (amount >= 0)
);
```

## Support Tickets

```sql
CREATE TABLE IF NOT EXISTS boardroom.support_tickets (
    ticket_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    customer_id UUID
        REFERENCES boardroom.customers(customer_id),

    subject TEXT NOT NULL,
    category TEXT,
    priority TEXT NOT NULL DEFAULT 'medium',
    status TEXT NOT NULL DEFAULT 'open',
    opened_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    resolved_at TIMESTAMPTZ,
    assigned_to TEXT,

    CONSTRAINT valid_ticket_priority
        CHECK (
            priority IN (
                'low',
                'medium',
                'high',
                'critical'
            )
        ),

    CONSTRAINT valid_ticket_status
        CHECK (
            status IN (
                'open',
                'in_progress',
                'resolved',
                'closed'
            )
        )
);
```

---

# SQL Migration 005 — Audit Tables

Create `database/005_audit_tables.sql`.

## Query Audit

```sql
CREATE TABLE IF NOT EXISTS audit.query_audit (
    query_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id TEXT,
    telegram_user_id TEXT,
    original_question TEXT NOT NULL,
    query_type TEXT NOT NULL,
    sources_requested JSONB NOT NULL DEFAULT '[]'::jsonb,
    sources_used JSONB NOT NULL DEFAULT '[]'::jsonb,
    query_template TEXT,
    query_parameters JSONB NOT NULL DEFAULT '{}'::jsonb,
    database_results JSONB,
    document_chunks_used JSONB NOT NULL DEFAULT '[]'::jsonb,
    evidence_confidence NUMERIC(5,2),
    response_status TEXT,
    data_gaps JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

## Evidence Claims

```sql
CREATE TABLE IF NOT EXISTS audit.evidence_claims (
    claim_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id TEXT NOT NULL,
    claim_text TEXT NOT NULL,
    claim_type TEXT NOT NULL,
    source_ids JSONB NOT NULL DEFAULT '[]'::jsonb,
    verification_status TEXT NOT NULL,
    correction TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_claim_type
        CHECK (
            claim_type IN (
                'verified_fact',
                'interpretation',
                'assumption',
                'recommendation'
            )
        ),

    CONSTRAINT valid_verification_status
        CHECK (
            verification_status IN (
                'verified',
                'unsupported',
                'corrected',
                'conflicting',
                'not_applicable'
            )
        )
);
```

## Source Registry

```sql
CREATE TABLE IF NOT EXISTS audit.source_registry (
    source_id TEXT PRIMARY KEY,
    conversation_id TEXT NOT NULL,
    source_type TEXT NOT NULL,
    source_name TEXT NOT NULL,
    source_location TEXT,
    source_metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

---

# SQL Migration 006 — Indexes

Create `database/006_indexes.sql`:

```sql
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
```

---

# Python Setup Script

Create `scripts/setup_database.py`.

The script must:

- load `.env` when running locally;
- read `DATABASE_URL`;
- normalize `postgres://` to `postgresql://`;
- connect using Psycopg 3;
- create a migration-history table;
- run migrations in the correct order;
- skip completed migrations;
- execute each migration transactionally;
- rollback failed migrations;
- verify the required extension, schemas and tables;
- return a non-zero process exit code when setup fails;
- not print credentials.

Use this implementation:

```python
from __future__ import annotations

import argparse
import logging
import os
import sys
from pathlib import Path

import psycopg
from dotenv import load_dotenv


PROJECT_ROOT = Path(__file__).resolve().parent.parent
DATABASE_DIRECTORY = PROJECT_ROOT / "database"

MIGRATION_FILES = [
    "001_extensions.sql",
    "002_schemas.sql",
    "003_knowledge_tables.sql",
    "004_business_tables.sql",
    "005_audit_tables.sql",
    "006_indexes.sql",
]


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s",
)

logger = logging.getLogger(__name__)


def load_database_url() -> str:
    """Load and validate the PostgreSQL connection URL."""
    load_dotenv(PROJECT_ROOT / ".env")

    database_url = os.getenv("DATABASE_URL", "").strip()

    if not database_url:
        raise RuntimeError(
            "DATABASE_URL is missing. Add it to .env locally "
            "or to the Heroku application's config variables."
        )

    if database_url.startswith("postgres://"):
        database_url = (
            "postgresql://"
            + database_url[len("postgres://") :]
        )

    return database_url


def ensure_migration_table(
    connection: psycopg.Connection,
) -> None:
    """Create the table used to record completed migrations."""
    with connection.cursor() as cursor:
        cursor.execute(
            """
            CREATE TABLE IF NOT EXISTS public.boardroom_migrations (
                migration_name TEXT PRIMARY KEY,
                applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
            );
            """
        )


def migration_has_run(
    connection: psycopg.Connection,
    migration_name: str,
) -> bool:
    """Return True when the migration is already recorded."""
    with connection.cursor() as cursor:
        cursor.execute(
            """
            SELECT EXISTS (
                SELECT 1
                FROM public.boardroom_migrations
                WHERE migration_name = %s
            );
            """,
            (migration_name,),
        )

        result = cursor.fetchone()

    return bool(result and result[0])


def record_migration(
    connection: psycopg.Connection,
    migration_name: str,
) -> None:
    """Record a successfully executed migration."""
    with connection.cursor() as cursor:
        cursor.execute(
            """
            INSERT INTO public.boardroom_migrations (
                migration_name
            )
            VALUES (%s)
            ON CONFLICT (migration_name) DO NOTHING;
            """,
            (migration_name,),
        )


def run_migration(
    connection: psycopg.Connection,
    migration_path: Path,
    force: bool,
) -> None:
    """Run one SQL migration inside its own transaction."""
    migration_name = migration_path.name

    if (
        not force
        and migration_has_run(
            connection,
            migration_name,
        )
    ):
        logger.info(
            "Skipping already applied migration: %s",
            migration_name,
        )
        return

    if not migration_path.exists():
        raise FileNotFoundError(
            f"Migration file not found: {migration_path}"
        )

    migration_sql = migration_path.read_text(
        encoding="utf-8"
    ).strip()

    if not migration_sql:
        raise RuntimeError(
            f"Migration is empty: {migration_name}"
        )

    logger.info(
        "Running migration: %s",
        migration_name,
    )

    try:
        with connection.transaction():
            with connection.cursor() as cursor:
                cursor.execute(migration_sql)

            record_migration(
                connection,
                migration_name,
            )

    except Exception:
        logger.exception(
            "Migration failed: %s",
            migration_name,
        )
        raise

    logger.info(
        "Migration completed: %s",
        migration_name,
    )


def verify_setup(
    connection: psycopg.Connection,
) -> None:
    """Verify the extension, schemas and core tables."""
    checks = {
        "vector extension": """
            SELECT EXISTS (
                SELECT 1
                FROM pg_extension
                WHERE extname = 'vector'
            );
        """,
        "boardroom schema": """
            SELECT EXISTS (
                SELECT 1
                FROM information_schema.schemata
                WHERE schema_name = 'boardroom'
            );
        """,
        "knowledge schema": """
            SELECT EXISTS (
                SELECT 1
                FROM information_schema.schemata
                WHERE schema_name = 'knowledge'
            );
        """,
        "audit schema": """
            SELECT EXISTS (
                SELECT 1
                FROM information_schema.schemata
                WHERE schema_name = 'audit'
            );
        """,
        "documents table": """
            SELECT to_regclass(
                'knowledge.documents'
            ) IS NOT NULL;
        """,
        "sales table": """
            SELECT to_regclass(
                'boardroom.sales'
            ) IS NOT NULL;
        """,
        "query audit table": """
            SELECT to_regclass(
                'audit.query_audit'
            ) IS NOT NULL;
        """,
    }

    logger.info("Verifying database setup.")

    with connection.cursor() as cursor:
        for label, query in checks.items():
            cursor.execute(query)
            result = cursor.fetchone()

            passed = bool(result and result[0])

            if not passed:
                raise RuntimeError(
                    f"Verification failed: {label}"
                )

            logger.info(
                "Verified: %s",
                label,
            )


def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=(
            "Create or update the Boardroom AI v2 "
            "PostgreSQL schema."
        )
    )

    parser.add_argument(
        "--force",
        action="store_true",
        help=(
            "Run migrations even if they are already recorded. "
            "Use carefully."
        ),
    )

    return parser.parse_args()


def main() -> int:
    arguments = parse_arguments()
    database_url = load_database_url()

    logger.info("Connecting to PostgreSQL.")

    try:
        with psycopg.connect(
            database_url,
            connect_timeout=15,
            autocommit=False,
        ) as connection:
            ensure_migration_table(connection)
            connection.commit()

            for migration_name in MIGRATION_FILES:
                migration_path = (
                    DATABASE_DIRECTORY
                    / migration_name
                )

                run_migration(
                    connection=connection,
                    migration_path=migration_path,
                    force=arguments.force,
                )

                connection.commit()

            verify_setup(connection)

    except psycopg.Error as error:
        logger.error(
            "PostgreSQL error: %s",
            error,
        )
        return 1

    except Exception as error:
        logger.error(
            "Setup failed: %s",
            error,
        )
        return 1

    logger.info(
        "Boardroom AI v2 database setup completed."
    )

    return 0


if __name__ == "__main__":
    sys.exit(main())
```

---

# Database Check Script

Create `scripts/check_database.py`:

```python
from __future__ import annotations

import os
from pathlib import Path

import psycopg
from dotenv import load_dotenv


PROJECT_ROOT = Path(__file__).resolve().parent.parent

load_dotenv(PROJECT_ROOT / ".env")

database_url = os.getenv("DATABASE_URL", "").strip()

if not database_url:
    raise RuntimeError("DATABASE_URL is not configured.")

if database_url.startswith("postgres://"):
    database_url = (
        "postgresql://"
        + database_url[len("postgres://") :]
    )


query = """
SELECT
    table_schema,
    table_name
FROM information_schema.tables
WHERE table_schema IN (
    'boardroom',
    'knowledge',
    'audit'
)
ORDER BY
    table_schema,
    table_name;
"""


with psycopg.connect(
    database_url,
    connect_timeout=15,
) as connection:
    with connection.cursor() as cursor:
        cursor.execute(query)
        rows = cursor.fetchall()


print("\nBoardroom AI v2 tables:\n")

for schema_name, table_name in rows:
    print(f"{schema_name}.{table_name}")
```

---

# Local Execution Instructions

From PowerShell:

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
python scripts\setup_database.py
python scripts\check_database.py
```

Expected setup output should include successful verification of:

```text
vector extension
boardroom schema
knowledge schema
audit schema
knowledge.documents
boardroom.sales
audit.query_audit
```

Running the setup script again without `--force` must skip completed migrations.

---

# Heroku Execution Instructions

After deploying the repository to Heroku, the same setup must work with:

```powershell
heroku run python scripts/setup_database.py --app YOUR_HEROKU_APP_NAME
```

The script must read Heroku's existing `DATABASE_URL`.

No `.env` file should be required on Heroku.

---

# n8n Database Test

After setup, the database should be testable from an n8n Postgres node using:

```sql
SELECT
    current_database() AS database_name,
    NOW() AS database_time,
    EXISTS (
        SELECT 1
        FROM pg_extension
        WHERE extname = 'vector'
    ) AS pgvector_enabled;
```

Expected:

```json
{
  "database_name": "...",
  "database_time": "...",
  "pgvector_enabled": true
}
```

The following query should list all Boardroom AI v2 tables:

```sql
SELECT
    table_schema,
    table_name
FROM information_schema.tables
WHERE table_schema IN (
    'boardroom',
    'knowledge',
    'audit'
)
ORDER BY
    table_schema,
    table_name;
```

---

# Constraints

Codex must follow these constraints:

1. Do not alter Boardroom AI v1 workflows.
2. Do not modify or drop existing n8n tables.
3. Do not hard-code secrets.
4. Do not commit `.env`.
5. Do not log the full `DATABASE_URL`.
6. Do not add the vector embedding column until the embedding dimension is confirmed.
7. Use `IF NOT EXISTS` where practical.
8. Keep migrations idempotent.
9. Run each migration transactionally.
10. Return a non-zero exit code on failure.
11. Preserve any existing project dependencies.
12. Use type hints and readable logging.
13. Do not automatically seed fake data unless a separate seed script is explicitly requested.
14. Do not provision the Heroku Postgres add-on automatically.
15. Assume the user provisions Heroku Postgres manually and provides `DATABASE_URL`.

---

# Acceptance Criteria

The task is complete when:

- [ ] `requirements.txt` contains Psycopg and python-dotenv.
- [ ] `.env.example` contains an empty `DATABASE_URL`.
- [ ] `.gitignore` excludes real environment files.
- [ ] All six SQL migration files exist.
- [ ] `scripts/setup_database.py` exists and runs successfully.
- [ ] `scripts/check_database.py` exists and lists the created tables.
- [ ] PGVector is enabled.
- [ ] `boardroom`, `knowledge` and `audit` schemas exist.
- [ ] All specified tables exist.
- [ ] All specified indexes exist.
- [ ] Completed migrations are recorded in `public.boardroom_migrations`.
- [ ] Re-running setup skips completed migrations.
- [ ] A failed migration is rolled back.
- [ ] No n8n tables are changed.
- [ ] The setup works locally with `.env`.
- [ ] The setup works on Heroku using `DATABASE_URL`.
- [ ] No credentials appear in committed files or normal logs.

---

# Deliverables

Codex should provide:

1. The created and modified files.
2. A concise summary of the implementation.
3. Commands required to run the setup locally.
4. Commands required to run the setup on Heroku.
5. Any assumptions made.
6. Any errors encountered.
7. Confirmation that no v1 workflow or n8n table was modified.
