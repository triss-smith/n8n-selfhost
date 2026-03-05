#!/bin/bash
set -e

# ─────────────────────────────────────────
# n8n Backup Script
# Backs up n8n data volume + Postgres DB
# ─────────────────────────────────────────

BACKUP_DIR="./backups"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
mkdir -p "$BACKUP_DIR"

echo "Starting backup: $TIMESTAMP"

# Backup Postgres
echo "→ Dumping Postgres..."
source .env
docker compose exec -T postgres pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB" \
  | gzip > "$BACKUP_DIR/postgres_${TIMESTAMP}.sql.gz"

# Backup n8n data volume
echo "→ Backing up n8n volume..."
docker run --rm \
  --volumes-from "$(docker compose ps -q n8n)" \
  -v "$(pwd)/$BACKUP_DIR":/backup \
  alpine tar czf "/backup/n8n_data_${TIMESTAMP}.tar.gz" /home/node/.n8n

echo "Backup complete: $BACKUP_DIR"
ls -lh "$BACKUP_DIR"

# Prune backups older than 7 days
find "$BACKUP_DIR" -name "*.gz" -mtime +7 -delete
echo "Old backups pruned (>7 days)"
