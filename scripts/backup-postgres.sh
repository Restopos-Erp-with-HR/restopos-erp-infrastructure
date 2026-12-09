#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

AGE_RECIPIENT="${AGE_RECIPIENT:-$(grep '^AGE_RECIPIENT=' .env.production | cut -d= -f2-)}"
BACKUP_DIR="${BACKUP_DIR:-./backups}"
BACKUP_RETENTION_DAYS="${BACKUP_RETENTION_DAYS:-30}"
: "${AGE_RECIPIENT:?Set AGE_RECIPIENT in .env.production}"

mkdir -p "$BACKUP_DIR"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUTPUT="$BACKUP_DIR/restopos-postgres-$STAMP.dump.age"

docker compose --env-file .env.production -f docker-compose.production.yml \
  exec -T postgres sh -c 'pg_dump -U "$POSTGRES_USER" -Fc "$POSTGRES_DB"' \
  | age -r "$AGE_RECIPIENT" > "$OUTPUT"

test -s "$OUTPUT"
find "$BACKUP_DIR" -type f -name 'restopos-postgres-*.dump.age' \
  -mtime +"$BACKUP_RETENTION_DAYS" -delete

echo "Encrypted PostgreSQL backup created: $OUTPUT"
