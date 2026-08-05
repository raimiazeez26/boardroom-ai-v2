#!/usr/bin/env python3
"""
Complete Boardroom AI v2 PostgreSQL reset.

WARNING: This deletes every object in these schemas:
- public
- knowledge
- boardroom
- audit
- business

It then recreates an empty public schema so setup_database.py can rerun all
migrations from the beginning.

Use only on a dedicated Boardroom AI development/test database.

Install:
    pip install "psycopg[binary]"

Run:
    python reset_all_boardroom_ai.py --confirm RESET-ALL-BOARDROOM-AI
"""

import argparse
import os
import sys
from urllib.parse import urlsplit, urlunsplit

CONFIRMATION = "RESET-ALL-BOARDROOM-AI"

RESET_SQL = """
DROP SCHEMA IF EXISTS audit CASCADE;
DROP SCHEMA IF EXISTS boardroom CASCADE;
DROP SCHEMA IF EXISTS knowledge CASCADE;
DROP SCHEMA IF EXISTS business CASCADE;
DROP SCHEMA IF EXISTS public CASCADE;

CREATE SCHEMA public AUTHORIZATION CURRENT_USER;
GRANT ALL ON SCHEMA public TO CURRENT_USER;
GRANT USAGE ON SCHEMA public TO PUBLIC;
"""

VERIFY_SQL = """
SELECT
    EXISTS (
        SELECT 1 FROM information_schema.schemata
        WHERE schema_name = 'public'
    ),
    EXISTS (
        SELECT 1 FROM information_schema.schemata
        WHERE schema_name = 'knowledge'
    ),
    EXISTS (
        SELECT 1 FROM information_schema.schemata
        WHERE schema_name = 'boardroom'
    ),
    EXISTS (
        SELECT 1 FROM information_schema.schemata
        WHERE schema_name = 'audit'
    ),
    EXISTS (
        SELECT 1 FROM information_schema.schemata
        WHERE schema_name = 'business'
    ),
    (
        SELECT COUNT(*)
        FROM information_schema.tables
        WHERE table_schema = 'public'
    );
"""


def redact_url(url: str) -> str:
    try:
        parsed = urlsplit(url)
        user = parsed.username or ""
        host = parsed.hostname or ""
        port = f":{parsed.port}" if parsed.port else ""
        auth = f"{user}:***@" if user else ""
        return urlunsplit(
            (
                parsed.scheme,
                f"{auth}{host}{port}",
                parsed.path,
                parsed.query,
                parsed.fragment,
            )
        )
    except Exception:
        return "configured PostgreSQL database"


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--database-url",
        default=os.getenv("DATABASE_URL", ""),
        help="Defaults to DATABASE_URL.",
    )
    parser.add_argument("--confirm", required=True)
    args = parser.parse_args()

    if args.confirm != CONFIRMATION:
        print(
            f"Reset cancelled. Use --confirm {CONFIRMATION}",
            file=sys.stderr,
        )
        return 2

    database_url = args.database_url.strip()
    if not database_url:
        print("DATABASE_URL is missing.", file=sys.stderr)
        return 2

    try:
        import psycopg
    except ImportError:
        print(
            'Install psycopg first: pip install "psycopg[binary]"',
            file=sys.stderr,
        )
        return 2

    print("WARNING: destructive database reset")
    print(f"Target: {redact_url(database_url)}")
    print("Dropping public, knowledge, boardroom, audit, and business.")

    try:
        with psycopg.connect(database_url, autocommit=True) as conn:
            with conn.cursor() as cur:
                cur.execute(RESET_SQL)
                cur.execute(VERIFY_SQL)
                row = cur.fetchone()

        if row is None:
            raise RuntimeError("Verification returned no result.")

        public_exists = bool(row[0])
        knowledge_exists = bool(row[1])
        boardroom_exists = bool(row[2])
        audit_exists = bool(row[3])
        business_exists = bool(row[4])
        public_table_count = int(row[5])

        print("\nVerification:")
        print(f"  public_schema_exists: {public_exists}")
        print(f"  knowledge_schema_exists: {knowledge_exists}")
        print(f"  boardroom_schema_exists: {boardroom_exists}")
        print(f"  audit_schema_exists: {audit_exists}")
        print(f"  business_schema_exists: {business_exists}")
        print(f"  public_table_count: {public_table_count}")

        passed = (
            public_exists
            and not knowledge_exists
            and not boardroom_exists
            and not audit_exists
            and not business_exists
            and public_table_count == 0
        )

        if not passed:
            print("Reset verification failed.", file=sys.stderr)
            return 1

        print("\nReset completed successfully.")
        print("Next run:")
        print("  python scripts\\setup_database.py")
        return 0

    except Exception as exc:
        print(f"Reset failed: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
