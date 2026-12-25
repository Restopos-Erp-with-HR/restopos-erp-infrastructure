#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

AGE_IDENTITY="${AGE_IDENTITY:-$(grep '^AGE_IDENTITY=' .env.production | cut -d= -f2-)}"
: "${BACKUP_FILE:?Set BACKUP_FILE to an encrypted .dump.age file}"
: "${AGE_IDENTITY:?Set AGE_IDENTITY in .env.production}"
: "${CONFIRM_RESTORE:?Set CONFIRM_RESTORE=YES after verifying the target environment}"
if [[ "$CONFIRM_RESTORE" != "YES" ]]; then
  echo "Refusing restore. Set CONFIRM_RESTORE=YES to continue." >&2
  exit 1
fi
if [[ ! -f "$BACKUP_FILE" || ! -f "$AGE_IDENTITY" ]]; then
  echo "Backup or age identity file not found." >&2
  exit 1
fi

# Backups contain databases, not server roles. On a fresh server the roles named in
# the table grants must exist first, or every grant fails and clients cannot work.
docker compose --env-file .env.production -f docker-compose.production.yml \
  exec -T postgres sh -c 'psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' <<'SQL'
SELECT format('CREATE ROLE %I NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS', r)
FROM unnest(ARRAY['restopos_app', 'restopos_tenant']) AS r
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) \gexec
GRANT restopos_tenant TO CURRENT_USER;
SQL

echo "WARNING: this restores into the configured database and may overwrite existing data."
# One transaction: a damaged file or any other error leaves the database as it was.
# POSTGRES_USER must have the same name as on the server the backup came from.
age -d -i "$AGE_IDENTITY" "$BACKUP_FILE" \
  | docker compose --env-file .env.production -f docker-compose.production.yml \
      exec -T postgres sh -c 'pg_restore -U "$POSTGRES_USER" -d "$POSTGRES_DB" --clean --if-exists --no-owner --single-transaction --exit-on-error'

echo "Restore command completed. Run application smoke tests before reopening traffic."
