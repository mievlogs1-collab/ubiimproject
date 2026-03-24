#!/bin/bash
# FILE: deploy.sh
# ╔══════════════════════════════════════════════════════════════╗
# ║     UBIIM — One-Command Production Deployment                ║
# ║     Usage: ./deploy.sh                                       ║
# ╚══════════════════════════════════════════════════════════════╝
set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
BOLD='\033[1m'

info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
success() { echo -e "${GREEN}[✓]${NC} $1"; }
warn()    { echo -e "${YELLOW}[!]${NC} $1"; }
error()   { echo -e "${RED}[✗]${NC} $1"; exit 1; }

echo -e "${BOLD}"
echo "  ██╗   ██╗██████╗ ██╗██╗███╗   ███╗"
echo "  ██║   ██║██╔══██╗██║██║████╗ ████║"
echo "  ██║   ██║██████╔╝██║██║██╔████╔██║"
echo "  ██║   ██║██╔══██╗██║██║██║╚██╔╝██║"
echo "  ╚██████╔╝██████╔╝██║██║██║ ╚═╝ ██║"
echo "   ╚═════╝ ╚═════╝ ╚═╝╚═╝╚═╝     ╚═╝"
echo -e "${NC}"
echo -e "${BOLD}  Automate Everything. Intelligently.${NC}"
echo ""

# ── Step 1: Check prerequisites ──────────────────────────────────────────────
info "Checking prerequisites..."

command -v docker      >/dev/null || error "Docker not found. Install from https://docs.docker.com/get-docker/"
command -v docker-compose >/dev/null 2>&1 || \
  docker compose version >/dev/null 2>&1 || error "Docker Compose not found."
command -v node        >/dev/null || error "Node.js not found. Install v20 from https://nodejs.org"
command -v npm         >/dev/null || error "npm not found."

NODE_VERSION=$(node --version | cut -d. -f1 | tr -d v)
[[ "$NODE_VERSION" -ge 18 ]] || error "Node.js v18+ required. Found: $(node --version)"

success "Prerequisites OK"

# ── Step 2: Check .env ───────────────────────────────────────────────────────
info "Checking environment..."

if [[ ! -f .env ]]; then
  warn ".env not found — creating from template..."
  cp .env.example .env

  # Generate secure keys automatically
  ENC_KEY=$(node -e "console.log(require('crypto').randomBytes(32).toString('hex'))")
  JWT_KEY=$(node -e "console.log(require('crypto').randomBytes(32).toString('hex'))")
  DB_PASS=$(node -e "console.log(require('crypto').randomBytes(16).toString('hex'))")

  sed -i "s|replace_with_64_hex_chars_generated_above|$ENC_KEY|g"   .env
  sed -i "s|replace_with_strong_random_secret_minimum_32_chars|$JWT_KEY|g" .env
  sed -i "s|changeme|$DB_PASS|g" .env

  warn "⚠️  .env created with auto-generated keys."
  warn "   Please update WEBHOOK_BASE_URL and CANVAS_URL before going live!"
  echo ""
fi

# Validate required vars
required_vars=("UBIIM_ENCRYPTION_KEY" "JWT_SECRET" "WEBHOOK_BASE_URL")
for var in "${required_vars[@]}"; do
  val=$(grep "^${var}=" .env | cut -d= -f2-)
  if [[ -z "$val" || "$val" == *"replace"* || "$val" == *"your"* ]]; then
    error "$var is not configured in .env"
  fi
done

success "Environment OK"

# ── Step 3: Install + Build ──────────────────────────────────────────────────
info "Installing dependencies..."
npm install --frozen-lockfile --silent
success "Dependencies installed"

info "Building packages..."
npm run build --workspace=packages/types  --silent
npm run build --workspace=packages/engine --silent
npm run build --workspace=packages/blocks --silent
npm run build --workspace=packages/api    --silent
success "Packages built"

# ── Step 4: Docker build + start ─────────────────────────────────────────────
info "Starting Docker services..."
docker-compose up -d --build --remove-orphans

# Wait for DB
info "Waiting for database..."
max_tries=30; tries=0
until docker-compose exec -T db pg_isready -U ubiim -q 2>/dev/null; do
  tries=$((tries+1))
  [[ $tries -ge $max_tries ]] && error "Database did not start in time"
  sleep 2
done
success "Database ready"

# Wait for API
info "Waiting for API..."
tries=0
until curl -sf http://localhost:3000/health >/dev/null 2>&1; do
  tries=$((tries+1))
  [[ $tries -ge $max_tries ]] && error "API did not start in time"
  sleep 2
done
success "API ready"

# ── Step 5: Done ─────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}${BOLD}╔════════════════════════════════════════╗${NC}"
echo -e "${GREEN}${BOLD}║        UBIIM is now running! 🚀        ║${NC}"
echo -e "${GREEN}${BOLD}╚════════════════════════════════════════╝${NC}"
echo ""
BASE_URL=$(grep "^WEBHOOK_BASE_URL=" .env | cut -d= -f2)
echo -e "  ${BOLD}API:${NC}      ${BASE_URL}"
echo -e "  ${BOLD}Canvas:${NC}   ${BASE_URL/3000/5173} (dev) or build canvas for production"
echo -e "  ${BOLD}Health:${NC}   ${BASE_URL}/health"
echo ""
echo -e "  ${BOLD}Useful commands:${NC}"
echo "    docker-compose logs -f api     # Live API logs"
echo "    docker-compose logs -f db      # Database logs"
echo "    docker-compose down            # Stop all"
echo "    docker-compose restart api     # Restart API"
echo ""
