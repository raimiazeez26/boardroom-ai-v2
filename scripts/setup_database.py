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
    "007_vector_documents.sql",
    "008_document_ingestion_events.sql",
    "009_drive_sync_events.sql",
    "010_knowledge_retrieval_events.sql",
    "011_business_customers.sql",
    "012_specialist_agent_event.sql",
    "013_evidence_verification_events.sql",
    "014_source_labelling_events.sql",
    "015_conversations.sql",
    "016_telegram_users.sql",
    "017_api_clients.sql",
    "018_system_health_events.sql",
    "019_review_queue.sql",
    "020_reviewers.sql",
    "021_reviewer_assignment_events.sql",
    "022_telegram_users.sql",
    "023_executive_editor_events.sql",
    "024_consolidated_event_ledger.sql",
    "025_production_hardening_test_events.sql"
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
        "vector documents table": """
            SELECT to_regclass(
                'public.vector_documents'
            ) IS NOT NULL;
        """,
        "vector document dimensions": """
            SELECT EXISTS (
                SELECT 1
                FROM pg_attribute a
                JOIN pg_class c
                    ON c.oid = a.attrelid
                JOIN pg_namespace n
                    ON n.oid = c.relnamespace
                WHERE n.nspname = 'public'
                  AND c.relname = 'vector_documents'
                  AND a.attname = 'embedding'
                  AND format_type(
                      a.atttypid,
                      a.atttypmod
                  ) = 'vector(3072)'
            );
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
