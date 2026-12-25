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

# Tell the monitor. When this stays away for 26 hours the operator gets an alert, so a
# backup that fails, or was never scheduled, does not go unnoticed.
docker compose --env-file .env.production -f docker-compose.production.yml \
  exec -T core node -e '
    fetch(`http://127.0.0.1:${process.env.PORT}/api/v1/metrics/backup`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${process.env.INTERNAL_API_TOKEN}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ detail: process.argv[1] }),
    }).then((r) => process.exit(r.ok ? 0 : 1), () => process.exit(1));
  ' "$(du -h "$OUTPUT" | cut -f1)" \
  || echo "WARNING: the backup is fine, but the monitor could not be told" >&2
