#!/usr/bin/env bash
set -euo pipefail

BACKUP_DIR="${1:-./backups}"
RCLONE_REMOTE="${2:-}"
mkdir -p "$BACKUP_DIR"

TS="$(date -u +%Y%m%d_%H%M%S)"
DUMP_FILE="$BACKUP_DIR/exma_${TS}.dump"

echo "[BACKUP] Dumping PostgreSQL to $DUMP_FILE ..."
docker compose exec -T db sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc' > "$DUMP_FILE"
sha256sum "$DUMP_FILE" > "${DUMP_FILE}.sha256"
echo "[BACKUP] Created $DUMP_FILE"

if [ -n "$RCLONE_REMOTE" ]; then
  echo "[BACKUP] Syncing off-site to $RCLONE_REMOTE ..."
  rclone copy "$DUMP_FILE" "$RCLONE_REMOTE"
  rclone copy "${DUMP_FILE}.sha256" "$RCLONE_REMOTE"
fi
