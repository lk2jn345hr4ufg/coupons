#!/bin/bash

# Security Check Script for Coupon Project
# Проверяет открытые порты и firewall настройки

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔒 Coupon Security Check"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Determine environment
if [ -f "docker-compose.dev.yml" ]; then
    COMPOSE_FILE="docker-compose.dev.yml"
    ENV="DEV"
elif [ -f "docker-compose.prod.yml" ]; then
    COMPOSE_FILE="docker-compose.prod.yml"
    ENV="PROD"
else
    echo -e "${RED}❌ No docker-compose file found!${NC}"
    exit 1
fi

echo -e "Environment: ${GREEN}${ENV}${NC}"
echo ""

# 1. Check Docker exposed ports
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "1️⃣  Docker Exposed Ports"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Check if containers are running
if ! docker compose -f $COMPOSE_FILE ps | grep -q "Up"; then
    echo -e "${YELLOW}⚠️  Containers are not running. Start them first.${NC}"
    exit 0
fi

# Get exposed ports from docker-compose
echo "Ports exposed by Docker containers:"
docker compose -f $COMPOSE_FILE ps --format "table {{.Name}}\t{{.Ports}}" | grep -v "PORTS"
echo ""

# Check for dangerous exposed ports
DANGEROUS_PORTS=$(docker compose -f $COMPOSE_FILE ps --format "{{.Ports}}" | grep -E "0.0.0.0:(3306|6379|9000|5432|27017)" || true)

if [ -n "$DANGEROUS_PORTS" ]; then
    echo -e "${RED}❌ CRITICAL: Database/Cache ports exposed to internet!${NC}"
    echo "$DANGEROUS_PORTS"
    echo ""
    echo "These ports should NOT be exposed:"
    echo "  - 3306 (MySQL)"
    echo "  - 6379 (Redis)"
    echo "  - 9000 (PHP-FPM)"
    echo "  - 5432 (PostgreSQL)"
    echo "  - 27017 (MongoDB)"
    echo ""
    exit 1
else
    echo -e "${GREEN}✅ No dangerous ports exposed${NC}"
    echo ""
fi

# 2. Check listening ports on host
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "2️⃣  Listening Ports on Host"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "All listening ports on 0.0.0.0:"
sudo ss -tulpn | grep "0.0.0.0:" | awk '{print $5, $7}' | sort -u
echo ""

# Check for exposed database ports on host
DB_EXPOSED=$(sudo ss -tulpn | grep -E "0.0.0.0:(3306|6379|5432|27017)" || true)

if [ -n "$DB_EXPOSED" ]; then
    echo -e "${RED}❌ CRITICAL: Database ports listening on 0.0.0.0!${NC}"
    echo "$DB_EXPOSED"
    echo ""
    exit 1
else
    echo -e "${GREEN}✅ Database ports not exposed on host${NC}"
    echo ""
fi

# 3. Check UFW firewall
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "3️⃣  UFW Firewall Status"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if ! command -v ufw &> /dev/null; then
    echo -e "${RED}❌ UFW not installed!${NC}"
    echo "Install: sudo apt install ufw"
    echo ""
else
    UFW_STATUS=$(sudo ufw status | head -1)

    if echo "$UFW_STATUS" | grep -q "inactive"; then
        echo -e "${RED}❌ UFW is INACTIVE!${NC}"
        echo ""
        echo "Activate with:"
        echo "  sudo ufw default deny incoming"
        echo "  sudo ufw default allow outgoing"
        echo "  sudo ufw allow 22/tcp   # SSH"
        echo "  sudo ufw allow 80/tcp   # HTTP"
        echo "  sudo ufw allow 443/tcp  # HTTPS"
        echo "  sudo ufw enable"
        echo ""
    else
        echo -e "${GREEN}✅ UFW is active${NC}"
        echo ""
        sudo ufw status verbose
        echo ""

        # Check required ports
        UFW_RULES=$(sudo ufw status numbered)

        REQUIRED_PORTS=("22" "80" "443")
        for PORT in "${REQUIRED_PORTS[@]}"; do
            if echo "$UFW_RULES" | grep -q "$PORT"; then
                echo -e "${GREEN}✅ Port $PORT allowed${NC}"
            else
                echo -e "${YELLOW}⚠️  Port $PORT not explicitly allowed${NC}"
            fi
        done
        echo ""
    fi
fi

# 4. Check Docker network isolation
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "4️⃣  Docker Network Isolation"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Get network name
NETWORK_NAME=$(docker compose -f $COMPOSE_FILE config | grep -A 5 "networks:" | grep -v "networks:" | grep -v "driver:" | head -1 | awk '{print $1}' | tr -d ':')

if [ -n "$NETWORK_NAME" ]; then
    echo "Containers in network:"
    docker network inspect ${NETWORK_NAME} --format '{{range .Containers}}{{.Name}} {{end}}' 2>/dev/null || echo "Network not found"
    echo ""
    echo -e "${GREEN}✅ Using isolated Docker network${NC}"
else
    echo -e "${YELLOW}⚠️  Could not determine network name${NC}"
fi
echo ""

# 5. Check file permissions
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "5️⃣  Sensitive File Permissions"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Check .env files permissions
if [ -f ".env" ]; then
    ENV_PERMS=$(stat -c "%a" .env)
    if [ "$ENV_PERMS" -le "600" ]; then
        echo -e "${GREEN}✅ .env permissions: $ENV_PERMS${NC}"
    else
        echo -e "${YELLOW}⚠️  .env permissions: $ENV_PERMS (recommend 600)${NC}"
        echo "   Fix: chmod 600 .env"
    fi
fi

if [ -f "src/.env" ]; then
    APP_ENV_PERMS=$(stat -c "%a" src/.env)
    if [ "$APP_ENV_PERMS" -le "600" ]; then
        echo -e "${GREEN}✅ src/.env permissions: $APP_ENV_PERMS${NC}"
    else
        echo -e "${YELLOW}⚠️  src/.env permissions: $APP_ENV_PERMS (recommend 600)${NC}"
        echo "   Fix: chmod 600 src/.env"
    fi
fi
echo ""

# 6. Summary
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 Security Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "✅ Recommended configuration:"
echo "   • Only ports 80, 443 exposed to internet (via nginx)"
echo "   • MySQL, Redis, PHP-FPM isolated in Docker network"
echo "   • UFW firewall active with minimal rules"
echo "   • .env files with 600 permissions"
echo ""

# Check if external scan is needed
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🌐 External Port Scan"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "To scan from external network, run from another machine:"
echo ""
SERVER_IP=$(curl -s ifconfig.me 2>/dev/null || echo "YOUR_SERVER_IP")
echo "  nmap -p 1-65535 $SERVER_IP"
echo ""
echo "Expected result:"
echo "  PORT    STATE"
echo "  22/tcp  open     (SSH)"
echo "  80/tcp  open     (HTTP)"
echo "  443/tcp open     (HTTPS)"
echo ""
echo -e "${YELLOW}All other ports should be 'closed' or 'filtered'${NC}"
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${GREEN}✅ Security check complete!${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
