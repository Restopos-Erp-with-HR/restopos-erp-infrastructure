#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
AGE_IDENTITY="${AGE_IDENTITY:-$(grep '^AGE_IDENTITY=' .env.production | cut -d= -f2-)}"
: "${BACKUP_FILE:?Set BACKUP_FILE to an encrypted .dump.age file}"
: "${AGE_IDENTITY:?Set AGE_IDENTITY in .env.production}"
age -d -i "$AGE_IDENTITY" "$BACKUP_FILE" \
  | docker compose --env-file .env.production -f docker-compose.production.yml \
      exec -T postgres pg_restore --list >/dev/null
echo "Backup decryption and PostgreSQL archive validation succeeded."
