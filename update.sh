#!/bin/bash
set -e

# ─────────────────────────────────────────
# n8n Update Script
# Pulls latest image with minimal downtime
# ─────────────────────────────────────────

echo "Backing up before update..."
./scripts/backup.sh

echo "Pulling latest n8n image..."
docker compose pull n8n

echo "Restarting n8n..."
docker compose up -d --no-deps n8n

echo "Cleaning up old images..."
docker image prune -f

echo "Update complete!"
docker compose ps
