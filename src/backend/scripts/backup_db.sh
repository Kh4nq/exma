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
sha256sum -c "${DUMP_FILE}.sha256"
echo "[BACKUP] Created and verified $DUMP_FILE"

# Retain the latest 30 daily backups per NFR-12
ls -1t "$BACKUP_DIR"/exma_*.dump 2>/dev/null | tail -n +31 | while read -r OLD_DUMP; do
  rm -f "$OLD_DUMP" "${OLD_DUMP}.sha256"
done

if [ -n "$RCLONE_REMOTE" ]; then
  echo "[BACKUP] Syncing off-site to $RCLONE_REMOTE ..."
  rclone copy "$DUMP_FILE" "$RCLONE_REMOTE"
  rclone copy "${DUMP_FILE}.sha256" "$RCLONE_REMOTE"
fi
