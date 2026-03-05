#!/bin/bash
set -e

# ─────────────────────────────────────────
# n8n One-Click Self-Host Setup
# ─────────────────────────────────────────

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}"
echo "  ███╗   ██╗ █████╗ ███╗  ██╗"
echo "  ████╗  ██║██╔══██╗████╗ ██║"
echo "  ██╔██╗ ██║╚█████╔╝██╔██╗██║"
echo "  ██║╚██╗██║██╔══██╗██║╚████║"
echo "  ██║ ╚████║╚█████╔╝██║ ╚███║"
echo "  ╚═╝  ╚═══╝ ╚════╝ ╚═╝  ╚══╝  Self-Host Setup"
echo -e "${NC}"

# ── Dependency check ──────────────────────────────────────────────────────────
echo -e "${YELLOW}Checking dependencies...${NC}"

if ! command -v docker &>/dev/null; then
  echo -e "${RED}Docker not found. Installing...${NC}"
  curl -fsSL https://get.docker.com | sh
  sudo usermod -aG docker "$USER"
  echo -e "${GREEN}Docker installed.${NC}"
fi

if ! docker compose version &>/dev/null; then
  echo -e "${RED}Docker Compose plugin not found. Please update Docker to v2.x.${NC}"
  exit 1
fi

echo -e "${GREEN}Dependencies OK.${NC}"

# ── .env setup ────────────────────────────────────────────────────────────────
if [ ! -f .env ]; then
  cp .env.example .env
  echo -e "${YELLOW}Created .env from template.${NC}"
fi

echo ""
echo -e "${CYAN}Let's configure your n8n instance:${NC}"
echo ""

# Domain
read -rp "  Enter your domain (e.g. n8n.yourdomain.com): " DOMAIN
sed -i "s|DOMAIN=.*|DOMAIN=${DOMAIN}|" .env

# Timezone
read -rp "  Enter your timezone [America/Chicago]: " TIMEZONE
TIMEZONE="${TIMEZONE:-America/Chicago}"
sed -i "s|TIMEZONE=.*|TIMEZONE=${TIMEZONE}|" .env

# Generate secrets
echo ""
echo -e "${YELLOW}Generating secure keys...${NC}"

ENCRYPTION_KEY=$(openssl rand -hex 32)
POSTGRES_PASSWORD=$(openssl rand -hex 24)

sed -i "s|N8N_ENCRYPTION_KEY=.*|N8N_ENCRYPTION_KEY=${ENCRYPTION_KEY}|" .env
sed -i "s|POSTGRES_PASSWORD=.*|POSTGRES_PASSWORD=${POSTGRES_PASSWORD}|" .env

echo -e "${GREEN}Secrets generated and saved to .env${NC}"

# ── Start stack ───────────────────────────────────────────────────────────────
echo ""
echo -e "${YELLOW}Pulling images and starting n8n...${NC}"
docker compose pull
docker compose up -d

# ── Health check ──────────────────────────────────────────────────────────────
echo ""
echo -e "${YELLOW}Waiting for n8n to be ready...${NC}"
TRIES=0
until curl -sf "http://localhost:5678/healthz" &>/dev/null; do
  TRIES=$((TRIES + 1))
  if [ "$TRIES" -gt 30 ]; then
    echo -e "${RED}n8n did not start in time. Check logs: docker compose logs n8n${NC}"
    exit 1
  fi
  sleep 3
done

echo ""
echo -e "${GREEN}────────────────────────────────────────${NC}"
echo -e "${GREEN}  n8n is live!${NC}"
echo -e "${GREEN}  URL: https://${DOMAIN}${NC}"
echo -e "${GREEN}────────────────────────────────────────${NC}"
echo ""
echo -e "  Manage:  ${CYAN}docker compose ps${NC}"
echo -e "  Logs:    ${CYAN}docker compose logs -f n8n${NC}"
echo -e "  Stop:    ${CYAN}docker compose down${NC}"
echo -e "  Backup:  ${CYAN}./scripts/backup.sh${NC}"
echo -e "  Update:  ${CYAN}./scripts/update.sh${NC}"
echo ""
