#!/bin/bash

# ElGlow System Health Check Script
# Verifies that all components are running correctly

echo "╔═══════════════════════════════════════╗"
echo "║   ElGlow System Health Check          ║"
echo "╚═══════════════════════════════════════╝"
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

ERRORS=0

# Function to check service
check_service() {
    local name=$1
    local command=$2
    
    echo -n "Checking $name... "
    if eval $command > /dev/null 2>&1; then
        echo -e "${GREEN}✓ OK${NC}"
    else
        echo -e "${RED}✗ FAILED${NC}"
        ((ERRORS++))
    fi
}

# Function to check HTTP endpoint
check_http() {
    local name=$1
    local url=$2
    local expected=$3
    
    echo -n "Checking $name... "
    response=$(curl -s -o /dev/null -w "%{http_code}" "$url" 2>/dev/null)
    if [ "$response" = "$expected" ]; then
        echo -e "${GREEN}✓ OK (HTTP $response)${NC}"
    else
        echo -e "${RED}✗ FAILED (HTTP $response, expected $expected)${NC}"
        ((ERRORS++))
    fi
}

echo "=== System Services ==="
check_service "PostgreSQL" "systemctl is-active postgresql"
check_service "Nginx" "systemctl is-active nginx"
echo ""

echo "=== PM2 Processes ==="
if command -v pm2 &> /dev/null; then
    pm2 list | grep -q "elglow-api.*online"
    if [ $? -eq 0 ]; then
        echo -e "Backend (PM2): ${GREEN}✓ RUNNING${NC}"
    else
        echo -e "Backend (PM2): ${RED}✗ NOT RUNNING${NC}"
        ((ERRORS++))
    fi
else
    echo -e "${YELLOW}PM2 not installed or not in PATH${NC}"
fi
echo ""

echo "=== Database Connection ==="
if command -v psql &> /dev/null; then
    check_service "PostgreSQL Connection" "sudo -u postgres psql -d elglow -c 'SELECT 1' -t"
else
    echo -e "${YELLOW}psql not in PATH, skipping database check${NC}"
fi
echo ""

echo "=== Backend API ==="
# Check if API is responding
if curl -s http://localhost:9000 > /dev/null 2>&1; then
    echo -e "Backend API (localhost:9000): ${GREEN}✓ RESPONDING${NC}"
    
    # Try to get a sample endpoint
    if curl -s http://localhost:9000/services > /dev/null 2>&1; then
        echo -e "API Endpoints: ${GREEN}✓ ACCESSIBLE${NC}"
    else
        echo -e "API Endpoints: ${YELLOW}⚠ Limited access (may need auth)${NC}"
    fi
else
    echo -e "Backend API: ${RED}✗ NOT RESPONDING${NC}"
    ((ERRORS++))
fi
echo ""

echo "=== Frontend Files ==="
if [ -d "/var/www/elglow/frontend" ]; then
    if [ -f "/var/www/elglow/frontend/index.html" ]; then
        echo -e "Frontend files: ${GREEN}✓ FOUND${NC}"
    else
        echo -e "Frontend files: ${RED}✗ index.html NOT FOUND${NC}"
        ((ERRORS++))
    fi
else
    echo -e "Frontend directory: ${YELLOW}⚠ NOT FOUND${NC}"
fi
echo ""

echo "=== Disk Space ==="
disk_usage=$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')
if [ "$disk_usage" -lt 80 ]; then
    echo -e "Disk usage: ${GREEN}✓ $disk_usage% used${NC}"
elif [ "$disk_usage" -lt 90 ]; then
    echo -e "Disk usage: ${YELLOW}⚠ $disk_usage% used (warning)${NC}"
else
    echo -e "Disk usage: ${RED}✗ $disk_usage% used (critical)${NC}"
    ((ERRORS++))
fi
echo ""

echo "=== Memory Usage ==="
mem_usage=$(free | awk 'NR==2 {printf "%.0f", $3/$2 * 100}')
if [ "$mem_usage" -lt 80 ]; then
    echo -e "Memory usage: ${GREEN}✓ $mem_usage% used${NC}"
elif [ "$mem_usage" -lt 90 ]; then
    echo -e "Memory usage: ${YELLOW}⚠ $mem_usage% used (warning)${NC}"
else
    echo -e "Memory usage: ${RED}✗ $mem_usage% used (critical)${NC}"
fi
echo ""

echo "=== SSL Certificates (if configured) ==="
if command -v certbot &> /dev/null; then
    cert_count=$(sudo certbot certificates 2>/dev/null | grep -c "Certificate Name")
    if [ "$cert_count" -gt 0 ]; then
        echo -e "SSL certificates: ${GREEN}✓ $cert_count certificate(s) found${NC}"
        
        # Check for expiring certificates (within 30 days)
        expiring=$(sudo certbot certificates 2>/dev/null | grep -c "VALID: [0-2][0-9] days")
        if [ "$expiring" -gt 0 ]; then
            echo -e "${YELLOW}⚠ $expiring certificate(s) expiring soon${NC}"
        fi
    else
        echo -e "SSL certificates: ${YELLOW}⚠ No certificates found${NC}"
    fi
else
    echo -e "${YELLOW}Certbot not installed, skipping SSL check${NC}"
fi
echo ""

echo "=== Nginx Configuration ==="
if nginx -t > /dev/null 2>&1; then
    echo -e "Nginx config: ${GREEN}✓ VALID${NC}"
else
    echo -e "Nginx config: ${RED}✗ INVALID${NC}"
    ((ERRORS++))
fi
echo ""

echo "=== Firewall Status ==="
if command -v ufw &> /dev/null; then
    if sudo ufw status | grep -q "Status: active"; then
        echo -e "UFW Firewall: ${GREEN}✓ ACTIVE${NC}"
        
        # Check if necessary ports are open
        if sudo ufw status | grep -q "80/tcp.*ALLOW"; then
            echo -e "  HTTP (80): ${GREEN}✓ OPEN${NC}"
        else
            echo -e "  HTTP (80): ${YELLOW}⚠ NOT OPEN${NC}"
        fi
        
        if sudo ufw status | grep -q "443/tcp.*ALLOW"; then
            echo -e "  HTTPS (443): ${GREEN}✓ OPEN${NC}"
        else
            echo -e "  HTTPS (443): ${YELLOW}⚠ NOT OPEN${NC}"
        fi
    else
        echo -e "UFW Firewall: ${YELLOW}⚠ NOT ACTIVE${NC}"
    fi
else
    echo -e "${YELLOW}UFW not installed${NC}"
fi
echo ""

echo "=== Recent Errors ==="
if [ -f "/var/www/elglow/backend/logs/err.log" ]; then
    error_count=$(wc -l < /var/www/elglow/backend/logs/err.log)
    if [ "$error_count" -eq 0 ]; then
        echo -e "Backend errors: ${GREEN}✓ No recent errors${NC}"
    else
        echo -e "Backend errors: ${YELLOW}⚠ $error_count lines in error log${NC}"
        echo "  Last 3 errors:"
        tail -n 3 /var/www/elglow/backend/logs/err.log | sed 's/^/    /'
    fi
else
    echo -e "${YELLOW}Error log not found${NC}"
fi
echo ""

# Summary
echo "╔═══════════════════════════════════════╗"
if [ $ERRORS -eq 0 ]; then
    echo -e "║  ${GREEN}Status: ALL SYSTEMS OPERATIONAL${NC}      ║"
else
    echo -e "║  ${RED}Status: $ERRORS ERROR(S) DETECTED${NC}          ║"
fi
echo "╚═══════════════════════════════════════╝"
echo ""

if [ $ERRORS -gt 0 ]; then
    echo -e "${YELLOW}Troubleshooting tips:${NC}"
    echo "  - Check PM2 logs: pm2 logs elglow-api"
    echo "  - Check Nginx logs: sudo tail -f /var/log/nginx/error.log"
    echo "  - Check system logs: journalctl -xe"
    echo "  - Restart services: pm2 restart elglow-api && sudo systemctl restart nginx"
    echo ""
    exit 1
fi

exit 0
