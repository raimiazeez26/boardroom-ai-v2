# Boardroom AI v2

Boardroom AI v2 is a standalone workflow and database package for an evidence-grounded business advisory system built around n8n, PostgreSQL, PGVector, Telegram, and API/web delivery channels.

This folder is structured so it can live in its own repository without depending on the parent `n8n-local` workspace.

## What is included

- `database/`: ordered SQL migrations, validation scripts, and reset/install helpers
- `scripts/`: Python setup, verification, and reset utilities
- `workflows/`: main n8n workflow exports
- `workflows_working/`: working copies and alternate workflow exports
- `requirements.txt`: Python dependencies for the database utility scripts
- `.env.example`: example environment configuration

## Quick start

1. Create a local virtual environment.
2. Copy `.env.example` to `.env` and set `DATABASE_URL`.
3. Install dependencies from `requirements.txt`.
4. Run `python scripts/setup_database.py`.
5. Run `python scripts/check_database.py`.

## Suggested standalone repo workflow

After moving this folder to its own location, you can initialize and publish it with:

```powershell
git init -b main
git add .
git commit -m "Initial Boardroom AI v2 import"
git remote add origin YOUR_REPO_URL
git push -u origin main
```

## Documentation

- `Boardroom_AI_v2_Client_Overview_README.md`
- `Boardroom_AI_v2_Technical_README.md`
- `README_FULL_SYSTEM_TESTING.md`
- `README_FULL_SYSTEM_TESTING_WITH_MOCK_DATA.md`
- `boardroom-ai-v2-database-setup-codex.md`

## Notes

- `.env` is intentionally ignored and should not be committed.
- `.venv/` is ignored so local Python environments do not pollute the repo.
- `database.zip` is kept as a binary asset and marked accordingly in `.gitattributes`.
