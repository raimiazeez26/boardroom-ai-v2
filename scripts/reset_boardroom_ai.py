#!/usr/bin/env python3
"""
Boardroom AI v2 — destructive database reset utility.

Deletes:
- public.vector_documents
- audit schema
- boardroom schema
- knowledge schema
- business schema

Retains:
- public schema
- unrelated public tables
- vector and pgcrypto extensions

Usage:
    python reset_boardroom_ai.py --confirm RESET-BOARDROOM-AI
"""

from __future__ import annotations

import argparse
import os
import sys
from typing import Any

CONFIRMATION_TEXT = "RESET-BOARDROOM-AI"

RESET_SQL = """
BEGIN;
DROP TABLE IF EXISTS public.vector_documents CASCADE;
DROP SCHEMA IF EXISTS audit CASCADE;
DROP SCHEMA IF EXISTS boardroom CASCADE;
DROP SCHEMA IF EXISTS knowledge CASCADE;
DROP SCHEMA IF EXISTS business CASCADE;
COMMIT;
"""

VERIFY_SQL = """
SELECT
    to_regclass('public.vector_documents') AS public_vector_table,
    EXISTS (
        SELECT 1 FROM information_schema.schemata
        WHERE schema_name = 'knowledge'
    ) AS knowledge_schema_exists,
    EXISTS (
        SELECT 1 FROM information_schema.schemata
        WHERE schema_name = 'boardroom'
    ) AS boardroom_schema_exists,
    EXISTS (
        SELECT 1 FROM information_schema.schemata
        WHERE schema_name = 'audit'
    ) AS audit_schema_exists,
    EXISTS (
        SELECT 1 FROM information_schema.schemata
        WHERE schema_name = 'business'
    ) AS business_schema_exists;
"""


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Delete all Boardroom AI v2 database objects."
    )
    parser.add_argument(
        "--database-url",
        default=os.getenv("DATABASE_URL", ""),
        help="PostgreSQL URL. Defaults to DATABASE_URL.",
    )
    parser.add_argument(
        "--confirm",
        required=True,
        help=f"Must exactly equal {CONFIRMATION_TEXT!r}.",
    )
    parser.add_argument(
        "--drop-extensions",
        action="store_true",
        help="Also drop vector and pgcrypto. Use only on a dedicated database.",
    )
    return parser.parse_args()


def load_driver() -> tuple[str, Any]:
    try:
        import psycopg  # type: ignore
        return "psycopg", psycopg
    except ImportError:
        try:
            import psycopg2  # type: ignore
            return "psycopg2", psycopg2
        except ImportError as exc:
            raise RuntimeError(
                "Install a PostgreSQL driver:\n"
                "  pip install 'psycopg[binary]'\n"
                "or:\n"
                "  pip install psycopg2-binary"
            ) from exc


def redact_url(url: str) -> str:
    if "@" not in url:
        return "configured PostgreSQL database"
    prefix, suffix = url.rsplit("@", 1)
    scheme = prefix.split("://", 1)[0] if "://" in prefix else "postgresql"
    user = prefix.split("://", 1)[-1].split(":", 1)[0]
    return f"{scheme}://{user}:***@{suffix}"


def verification_result(cursor: Any) -> dict[str, Any]:
    cursor.execute(VERIFY_SQL)
    row = cursor.fetchone()
    if row is None:
        raise RuntimeError("Verification returned no result.")
    return {
        "public_vector_table": row[0],
        "knowledge_schema_exists": bool(row[1]),
        "boardroom_schema_exists": bool(row[2]),
        "audit_schema_exists": bool(row[3]),
        "business_schema_exists": bool(row[4]),
    }


def reset_psycopg(driver: Any, url: str, drop_extensions: bool) -> dict[str, Any]:
    with driver.connect(url) as connection:
        with connection.cursor() as cursor:
            cursor.execute(RESET_SQL)
            if drop_extensions:
                cursor.execute("DROP EXTENSION IF EXISTS vector CASCADE;")
                cursor.execute("DROP EXTENSION IF EXISTS pgcrypto CASCADE;")
            result = verification_result(cursor)
        connection.commit()
    return result


def reset_psycopg2(driver: Any, url: str, drop_extensions: bool) -> dict[str, Any]:
    connection = driver.connect(url)
    try:
        connection.autocommit = False
        cursor = connection.cursor()
        try:
            cursor.execute(RESET_SQL)
            if drop_extensions:
                cursor.execute("DROP EXTENSION IF EXISTS vector CASCADE;")
                cursor.execute("DROP EXTENSION IF EXISTS pgcrypto CASCADE;")
            result = verification_result(cursor)
            connection.commit()
            return result
        except Exception:
            connection.rollback()
            raise
        finally:
            cursor.close()
    finally:
        connection.close()


def main() -> int:
    args = parse_args()

    if args.confirm != CONFIRMATION_TEXT:
        print(
            f"Reset cancelled: --confirm must equal {CONFIRMATION_TEXT!r}.",
            file=sys.stderr,
        )
        return 2

    url = args.database_url.strip()
    if not url:
        print(
            "DATABASE_URL is missing. Set it or use --database-url.",
            file=sys.stderr,
        )
        return 2

    print("WARNING: This permanently deletes Boardroom AI v2 data.")
    print(f"Target: {redact_url(url)}")
    print("Removing public.vector_documents and the audit, boardroom,")
    print("knowledge, and business schemas.")

    if args.drop_extensions:
        print("The vector and pgcrypto extensions will also be removed.")

    try:
        driver_name, driver = load_driver()
        if driver_name == "psycopg":
            result = reset_psycopg(driver, url, args.drop_extensions)
        else:
            result = reset_psycopg2(driver, url, args.drop_extensions)
    except Exception as exc:
        print(f"Reset failed: {exc}", file=sys.stderr)
        return 1

    print("\nReset verification:")
    for key, value in result.items():
        print(f"  {key}: {value}")

    passed = (
        result["public_vector_table"] is None
        and not result["knowledge_schema_exists"]
        and not result["boardroom_schema_exists"]
        and not result["audit_schema_exists"]
        and not result["business_schema_exists"]
    )

    if not passed:
        print("Reset verification failed.", file=sys.stderr)
        return 1

    print("\nBoardroom AI v2 database objects were removed successfully.")
    print("The public schema and unrelated public tables were retained.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
