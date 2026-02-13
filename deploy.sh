#!/bin/bash

# ElGlow Deployment Script for Ubuntu Server
# This script automates the initial deployment setup

set -e  # Exit on error

echo "╔═══════════════════════════════════════╗"
echo "║   ElGlow Deployment Setup Script     ║"
echo "╚═══════════════════════════════════════╝"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running as root
if [[ $EUID -eq 0 ]]; then
   echo -e "${RED}This script should NOT be run as root${NC}"
   echo "Run as a regular user with sudo privileges"
   exit 1
fi

echo -e "${YELLOW}This script will:${NC}"
echo "  1. Install Node.js, PostgreSQL, Nginx, PM2"
echo "  2. Create database and user"
echo "  3. Setup application directories"
echo "  4. Configure Nginx"
echo ""
read -p "Continue? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    exit 1
fi

# Collect configuration
echo ""
echo -e "${GREEN}Configuration:${NC}"
read -p "Enter your domain (e.g., elglow.yourdomain.com): " DOMAIN
read -p "Enter API subdomain (e.g., api.elglow.yourdomain.com): " API_DOMAIN
read -p "Enter database name [elglow]: " DB_NAME
DB_NAME=${DB_NAME:-elglow}
read -p "Enter database user [elglow_user]: " DB_USER
DB_USER=${DB_USER:-elglow_user}
read -sp "Enter database password (will be generated if empty): " DB_PASSWORD
echo ""
if [ -z "$DB_PASSWORD" ]; then
    DB_PASSWORD=$(openssl rand -base64 24)
    echo -e "${YELLOW}Generated database password: ${DB_PASSWORD}${NC}"
fi

# Generate JWT secret
JWT_SECRET=$(openssl rand -base64 32)
echo -e "${YELLOW}Generated JWT secret: ${JWT_SECRET}${NC}"
echo ""
read -p "Press Enter to continue..."

# Update system
echo ""
echo -e "${GREEN}[1/8] Updating system...${NC}"
sudo apt update && sudo apt upgrade -y

# Install Node.js
echo ""
echo -e "${GREEN}[2/8] Installing Node.js 18...${NC}"
if ! command -v node &> /dev/null; then
    curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
    sudo apt install -y nodejs
fi
echo "Node version: $(node --version)"
echo "NPM version: $(npm --version)"

# Install PostgreSQL
echo ""
echo -e "${GREEN}[3/8] Installing PostgreSQL...${NC}"
if ! command -v psql &> /dev/null; then
    sudo apt install -y postgresql postgresql-contrib
    sudo systemctl enable postgresql
    sudo systemctl start postgresql
fi

# Create database and user
echo ""
echo -e "${GREEN}[4/8] Setting up database...${NC}"
sudo -u postgres psql -c "CREATE DATABASE ${DB_NAME};" 2>/dev/null || echo "Database ${DB_NAME} already exists"
sudo -u postgres psql -c "CREATE USER ${DB_USER} WITH ENCRYPTED PASSWORD '${DB_PASSWORD}';" 2>/dev/null || echo "User ${DB_USER} already exists"
sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE ${DB_NAME} TO ${DB_USER};"
echo "Database setup complete"

# Install Nginx
echo ""
echo -e "${GREEN}[5/8] Installing Nginx...${NC}"
if ! command -v nginx &> /dev/null; then
    sudo apt install -y nginx
    sudo systemctl enable nginx
    sudo systemctl start nginx
fi

# Install PM2
echo ""
echo -e "${GREEN}[6/8] Installing PM2...${NC}"
if ! command -v pm2 &> /dev/null; then
    sudo npm install -g pm2
fi

# Create application directories
echo ""
echo -e "${GREEN}[7/8] Creating application directories...${NC}"
sudo mkdir -p /var/www/elglow/{backend,frontend}
sudo chown -R $USER:$USER /var/www/elglow

# Create backend .env file
echo ""
echo -e "${GREEN}[8/8] Creating configuration files...${NC}"
mkdir -p /var/www/elglow/backend
cat > /var/www/elglow/backend/.env.production << EOF
# Database
DB_HOST=localhost
DB_PORT=5432
DB_USERNAME=${DB_USER}
DB_PASSWORD=${DB_PASSWORD}
DB_DATABASE=${DB_NAME}

# JWT
JWT_SECRET=${JWT_SECRET}

# Application
NODE_ENV=production
PORT=9000
CORS_ORIGIN=https://${DOMAIN}
EOF

chmod 600 /var/www/elglow/backend/.env.production

# Create Nginx config for API
sudo tee /etc/nginx/sites-available/elglow-api > /dev/null << EOF
server {
    listen 80;
    server_name ${API_DOMAIN};

    location / {
        proxy_pass http://localhost:9000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_cache_bypass \$http_upgrade;
        
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
    }

    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
}
EOF

# Create Nginx config for Frontend
sudo tee /etc/nginx/sites-available/elglow-frontend > /dev/null << EOF
server {
    listen 80;
    server_name ${DOMAIN} www.${DOMAIN};

    root /var/www/elglow/frontend;
    index index.html;

    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_types text/plain text/css text/xml text/javascript application/x-javascript application/xml+rss application/javascript application/json;

    location ~* \.(jpg|jpeg|png|gif|ico|css|js|woff|woff2)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
    }

    location / {
        try_files \$uri \$uri/ /index.html;
    }

    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header Referrer-Policy "no-referrer-when-downgrade" always;
}
EOF

# Enable sites
sudo ln -sf /etc/nginx/sites-available/elglow-api /etc/nginx/sites-enabled/
sudo ln -sf /etc/nginx/sites-available/elglow-frontend /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default

# Test Nginx config
sudo nginx -t

# Reload Nginx
sudo systemctl reload nginx

# Create PM2 ecosystem file
cat > /var/www/elglow/backend/ecosystem.config.js << 'EOF'
module.exports = {
  apps: [{
    name: 'elglow-api',
    script: './dist/main.js',
    instances: 2,
    exec_mode: 'cluster',
    env: {
      NODE_ENV: 'production',
    },
    env_file: '.env.production',
    error_file: './logs/err.log',
    out_file: './logs/out.log',
    log_date_format: 'YYYY-MM-DD HH:mm:ss Z',
    merge_logs: true,
    autorestart: true,
    max_restarts: 10,
    min_uptime: '10s',
    max_memory_restart: '500M',
  }],
};
EOF

# Create backup script
sudo tee /usr/local/bin/backup-elglow.sh > /dev/null << EOF
#!/bin/bash
BACKUP_DIR="/var/backups/elglow"
DATE=\$(date +%Y%m%d_%H%M%S)
FILENAME="elglow_backup_\$DATE.sql.gz"

mkdir -p \$BACKUP_DIR
sudo -u postgres pg_dump ${DB_NAME} | gzip > "\$BACKUP_DIR/\$FILENAME"
find \$BACKUP_DIR -name "elglow_backup_*.sql.gz" -mtime +7 -delete
echo "Backup completed: \$FILENAME"
EOF

sudo chmod +x /usr/local/bin/backup-elglow.sh

# Setup UFW firewall
echo ""
read -p "Configure firewall (UFW)? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${GREEN}Configuring firewall...${NC}"
    sudo apt install -y ufw
    sudo ufw allow 22/tcp
    sudo ufw allow 80/tcp
    sudo ufw allow 443/tcp
    sudo ufw --force enable
    echo "Firewall configured"
fi

# Summary
echo ""
echo -e "${GREEN}╔═══════════════════════════════════════╗${NC}"
echo -e "${GREEN}║     Deployment Setup Complete!        ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Next Steps:${NC}"
echo ""
echo "1. Upload your backend code to:"
echo "   /var/www/elglow/backend/"
echo ""
echo "2. Install dependencies and build:"
echo "   cd /var/www/elglow/backend"
echo "   npm install --production"
echo "   npm run build"
echo ""
echo "3. Start the backend with PM2:"
echo "   pm2 start ecosystem.config.js"
echo "   pm2 save"
echo "   pm2 startup"
echo ""
echo "4. Build and upload Flutter web app:"
echo "   (On local machine) flutter build web --release"
echo "   scp -r build/web/* user@server:/var/www/elglow/frontend/"
echo ""
echo "5. Setup SSL certificates:"
echo "   sudo apt install certbot python3-certbot-nginx"
echo "   sudo certbot --nginx -d ${API_DOMAIN}"
echo "   sudo certbot --nginx -d ${DOMAIN}"
echo ""
echo -e "${YELLOW}Configuration saved:${NC}"
echo "  Backend env: /var/www/elglow/backend/.env.production"
echo "  Nginx API: /etc/nginx/sites-available/elglow-api"
echo "  Nginx Frontend: /etc/nginx/sites-available/elglow-frontend"
echo ""
echo -e "${YELLOW}Database credentials:${NC}"
echo "  Database: ${DB_NAME}"
echo "  User: ${DB_USER}"
echo "  Password: ${DB_PASSWORD}"
echo "  JWT Secret: ${JWT_SECRET}"
echo ""
echo -e "${RED}IMPORTANT: Save these credentials securely!${NC}"
echo ""
echo "For detailed instructions, see: DEPLOYMENT.md"
