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
