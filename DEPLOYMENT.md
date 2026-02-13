# ElGlow - Production Deployment Guide

Complete guide to deploying ElGlow (Flutter frontend + NestJS backend) on Ubuntu server.

---

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [Server Setup](#server-setup)
3. [Database Setup](#database-setup)
4. [Backend Deployment](#backend-deployment)
5. [Frontend Deployment](#frontend-deployment)
6. [Nginx Configuration](#nginx-configuration)
7. [SSL/HTTPS Setup](#ssl-https-setup)
8. [Process Management](#process-management)
9. [Environment Variables](#environment-variables)
10. [Security Hardening](#security-hardening)
11. [Maintenance](#maintenance)
12. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### Required Software
- Ubuntu Server 20.04 LTS or later
- Node.js 18+ and npm
- PostgreSQL 14+
- Nginx
- PM2 (process manager)
- Certbot (for SSL)

### Domain Requirements
- A registered domain name
- DNS A record pointing to your server's IP address
- Example: `elglow.yourdomain.com` → `your.server.ip.address`

---

## Server Setup

### 1. Update System
```bash
sudo apt update && sudo apt upgrade -y
```

### 2. Install Node.js 18
```bash
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt install -y nodejs
node --version  # Should show v18.x
npm --version
```

### 3. Install PostgreSQL
```bash
sudo apt install -y postgresql postgresql-contrib
sudo systemctl enable postgresql
sudo systemctl start postgresql
```

### 4. Install Nginx
```bash
sudo apt install -y nginx
sudo systemctl enable nginx
sudo systemctl start nginx
```

### 5. Install PM2
```bash
sudo npm install -g pm2
pm2 --version
```

### 6. Install Certbot (for SSL)
```bash
sudo apt install -y certbot python3-certbot-nginx
```

---

## Database Setup

### 1. Create PostgreSQL Database and User
```bash
# Switch to postgres user
sudo -u postgres psql

# In PostgreSQL shell:
CREATE DATABASE elglow;
CREATE USER elglow_user WITH ENCRYPTED PASSWORD 'your_secure_password_here';
GRANT ALL PRIVILEGES ON DATABASE elglow TO elglow_user;
\q
```

### 2. Configure PostgreSQL for Remote Access (if needed)
```bash
# Edit postgresql.conf
sudo nano /etc/postgresql/14/main/postgresql.conf

# Change: listen_addresses = 'localhost' to 'listen_addresses = '*''
# (Only if backend is on different server)

# Edit pg_hba.conf
sudo nano /etc/postgresql/14/main/pg_hba.conf

# Add: host    elglow    elglow_user    127.0.0.1/32    md5

# Restart PostgreSQL
sudo systemctl restart postgresql
```

---

## Backend Deployment

### 1. Create Deployment Directory
```bash
sudo mkdir -p /var/www/elglow
sudo chown $USER:$USER /var/www/elglow
cd /var/www/elglow
```

### 2. Clone or Upload Backend Code
```bash
# Option A: Clone from Git
git clone https://github.com/yourusername/elglow.git .

# Option B: Upload files via SCP from local machine
# From your local machine:
# scp -r /home/bryan/ElGlow/backend/* user@your-server:/var/www/elglow/backend/
```

### 3. Install Backend Dependencies
```bash
cd /var/www/elglow/backend
npm install --production
```

### 4. Build Backend
```bash
npm run build
```

### 5. Create Production Environment File
```bash
nano /var/www/elglow/backend/.env.production
```

Add the following:
```env
# Database
DB_HOST=localhost
DB_PORT=5432
DB_USERNAME=elglow_user
DB_PASSWORD=your_secure_password_here
DB_DATABASE=elglow

# JWT
JWT_SECRET=your_very_secure_jwt_secret_min_32_chars_long

# App
NODE_ENV=production
PORT=9000

# CORS
CORS_ORIGIN=https://elglow.yourdomain.com
```

**Important Security Notes:**
- Generate strong random passwords: `openssl rand -base64 32`
- Never commit `.env.production` to Git
- Set proper file permissions: `chmod 600 .env.production`

### 6. Run Database Migrations
```bash
# If using TypeORM migrations
npm run migration:run

# Or let TypeORM sync (development only, not recommended for production)
# Set synchronize: false in production config
```

---

## Frontend Deployment

### 1. Build Flutter Web App (on your local machine)
```bash
cd /home/bryan/ElGlow/app

# Update API endpoint for production
# Edit lib/core/api/api_client.dart
# Change baseUrl to: https://api.elglow.yourdomain.com

# Build for web
flutter build web --release --web-renderer canvaskit
```

### 2. Upload Build to Server
```bash
# From local machine, upload build files
scp -r build/web/* user@your-server:/var/www/elglow/frontend/
```

### 3. Set Proper Permissions
```bash
# On server
sudo chown -R www-data:www-data /var/www/elglow/frontend
sudo chmod -R 755 /var/www/elglow/frontend
```

---

## Nginx Configuration

### 1. Create Nginx Config for Backend API
```bash
sudo nano /etc/nginx/sites-available/elglow-api
```

Add:
```nginx
server {
    listen 80;
    server_name api.elglow.yourdomain.com;

    # API reverse proxy
    location / {
        proxy_pass http://localhost:9000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
        
        # Timeouts
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
    }

    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
}
```

### 2. Create Nginx Config for Frontend
```bash
sudo nano /etc/nginx/sites-available/elglow-frontend
```

Add:
```nginx
server {
    listen 80;
    server_name elglow.yourdomain.com www.elglow.yourdomain.com;

    root /var/www/elglow/frontend;
    index index.html;

    # Gzip compression
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_types text/plain text/css text/xml text/javascript application/x-javascript application/xml+rss application/javascript application/json;

    # Cache static assets
    location ~* \.(jpg|jpeg|png|gif|ico|css|js|woff|woff2)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
    }

    # Flutter web app
    location / {
        try_files $uri $uri/ /index.html;
    }

    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header Referrer-Policy "no-referrer-when-downgrade" always;
}
```

### 3. Enable Sites
```bash
sudo ln -s /etc/nginx/sites-available/elglow-api /etc/nginx/sites-enabled/
sudo ln -s /etc/nginx/sites-available/elglow-frontend /etc/nginx/sites-enabled/

# Remove default site
sudo rm /etc/nginx/sites-enabled/default

# Test configuration
sudo nginx -t

# Reload Nginx
sudo systemctl reload nginx
```

---

## SSL/HTTPS Setup

### 1. Obtain SSL Certificates
```bash
# For API subdomain
sudo certbot --nginx -d api.elglow.yourdomain.com

# For frontend
sudo certbot --nginx -d elglow.yourdomain.com -d www.elglow.yourdomain.com
```

### 2. Auto-renewal Setup
```bash
# Test renewal
sudo certbot renew --dry-run

# Certbot automatically sets up a cron job for renewal
# Verify it exists:
sudo systemctl status certbot.timer
```

### 3. Update Flutter API Client (if needed)
After SSL is enabled, update your Flutter app's API endpoint:
```dart
// lib/core/api/api_client.dart
static const String baseUrl = 'https://api.elglow.yourdomain.com';
```

Rebuild and redeploy the Flutter app.

---

## Process Management

### 1. Create PM2 Ecosystem File
```bash
nano /var/www/elglow/backend/ecosystem.config.js
```

Add:
```javascript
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
```

### 2. Start Application with PM2
```bash
cd /var/www/elglow/backend

# Create logs directory
mkdir -p logs

# Start the app
pm2 start ecosystem.config.js

# Save PM2 configuration
pm2 save

# Setup PM2 to start on boot
pm2 startup
# Follow the command it outputs (will generate a systemd service)
```

### 3. PM2 Useful Commands
```bash
# View logs
pm2 logs elglow-api

# Monitor
pm2 monit

# Restart
pm2 restart elglow-api

# Stop
pm2 stop elglow-api

# List all apps
pm2 list

# Delete app
pm2 delete elglow-api
```

---

## Environment Variables

### Backend Environment Variables Summary

Create `/var/www/elglow/backend/.env.production`:

```env
# Database
DB_HOST=localhost
DB_PORT=5432
DB_USERNAME=elglow_user
DB_PASSWORD=<generate-secure-password>
DB_DATABASE=elglow

# JWT
JWT_SECRET=<generate-min-32-char-secret>

# Application
NODE_ENV=production
PORT=9000
CORS_ORIGIN=https://elglow.yourdomain.com

# Optional: Rate limiting
RATE_LIMIT_TTL=60
RATE_LIMIT_MAX=100

# Optional: File uploads (if implemented)
MAX_FILE_SIZE=5242880
UPLOAD_PATH=/var/www/elglow/uploads
```

### Generate Secure Secrets
```bash
# Generate JWT secret (256-bit)
openssl rand -base64 32

# Generate database password
openssl rand -base64 24
```

---

## Security Hardening

### 1. Firewall Setup (UFW)
```bash
# Install UFW
sudo apt install -y ufw

# Allow SSH (IMPORTANT: do this first!)
sudo ufw allow 22/tcp

# Allow HTTP and HTTPS
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Allow PostgreSQL only from localhost (backend on same server)
sudo ufw deny 5432/tcp

# Enable firewall
sudo ufw enable

# Check status
sudo ufw status
```

### 2. Secure PostgreSQL
```bash
# Edit pg_hba.conf to only allow local connections
sudo nano /etc/postgresql/14/main/pg_hba.conf

# Keep only:
# local   all             all                                     peer
# host    elglow          elglow_user    127.0.0.1/32            md5

sudo systemctl restart postgresql
```

### 3. File Permissions
```bash
# Backend files
sudo chown -R $USER:$USER /var/www/elglow/backend
chmod 600 /var/www/elglow/backend/.env.production

# Frontend files
sudo chown -R www-data:www-data /var/www/elglow/frontend
sudo chmod -R 755 /var/www/elglow/frontend
```

### 4. Fail2Ban (Optional but recommended)
```bash
sudo apt install -y fail2ban

# Create jail for Nginx
sudo nano /etc/fail2ban/jail.local
```

Add:
```ini
[nginx-http-auth]
enabled = true

[nginx-noscript]
enabled = true

[nginx-badbots]
enabled = true
```

```bash
sudo systemctl restart fail2ban
```

### 5. Disable Root Login
```bash
sudo nano /etc/ssh/sshd_config

# Set: PermitRootLogin no
# Set: PasswordAuthentication no  # Use SSH keys only

sudo systemctl restart sshd
```

---

## Maintenance

### Updating the Application

#### Backend Updates
```bash
cd /var/www/elglow/backend

# Pull latest code
git pull origin main

# Install dependencies
npm install --production

# Run migrations (if any)
npm run migration:run

# Build
npm run build

# Restart with PM2
pm2 restart elglow-api

# Check logs
pm2 logs elglow-api --lines 50
```

#### Frontend Updates
```bash
# On local machine
cd /home/bryan/ElGlow/app
flutter build web --release --web-renderer canvaskit

# Upload to server
scp -r build/web/* user@your-server:/var/www/elglow/frontend/

# On server, clear browser cache or version assets
# Users may need to hard refresh (Ctrl+Shift+R)
```

### Database Backups

#### 1. Manual Backup
```bash
# Create backup
sudo -u postgres pg_dump elglow > elglow_backup_$(date +%Y%m%d_%H%M%S).sql

# Compress
gzip elglow_backup_*.sql
```

#### 2. Automated Daily Backups
```bash
# Create backup script
sudo nano /usr/local/bin/backup-elglow.sh
```

Add:
```bash
#!/bin/bash
BACKUP_DIR="/var/backups/elglow"
DATE=$(date +%Y%m%d_%H%M%S)
FILENAME="elglow_backup_$DATE.sql.gz"

mkdir -p $BACKUP_DIR

# Backup database
sudo -u postgres pg_dump elglow | gzip > "$BACKUP_DIR/$FILENAME"

# Keep only last 7 days
find $BACKUP_DIR -name "elglow_backup_*.sql.gz" -mtime +7 -delete

echo "Backup completed: $FILENAME"
```

```bash
# Make executable
sudo chmod +x /usr/local/bin/backup-elglow.sh

# Add to crontab (daily at 2 AM)
sudo crontab -e

# Add line:
0 2 * * * /usr/local/bin/backup-elglow.sh >> /var/log/elglow-backup.log 2>&1
```

#### 3. Restore from Backup
```bash
# Uncompress
gunzip elglow_backup_YYYYMMDD_HHMMSS.sql.gz

# Restore
sudo -u postgres psql elglow < elglow_backup_YYYYMMDD_HHMMSS.sql
```

### Monitoring

#### 1. Check Application Status
```bash
# PM2 status
pm2 status

# View logs
pm2 logs elglow-api --lines 100

# System resources
pm2 monit
```

#### 2. Check Nginx Logs
```bash
# Access logs
sudo tail -f /var/log/nginx/access.log

# Error logs
sudo tail -f /var/log/nginx/error.log
```

#### 3. Check PostgreSQL
```bash
# Connection to database
sudo -u postgres psql elglow

# In PostgreSQL:
SELECT count(*) FROM salons;
SELECT count(*) FROM sales;
\q
```

---

## Troubleshooting

### Backend Issues

#### 1. API Not Responding
```bash
# Check if Node.js process is running
pm2 list

# Check logs for errors
pm2 logs elglow-api --lines 50

# Restart
pm2 restart elglow-api

# Check Nginx is forwarding correctly
sudo nginx -t
sudo systemctl status nginx
```

#### 2. Database Connection Errors
```bash
# Check PostgreSQL is running
sudo systemctl status postgresql

# Test connection
psql -U elglow_user -d elglow -h localhost

# Check credentials in .env.production
nano /var/www/elglow/backend/.env.production

# Check pg_hba.conf
sudo nano /etc/postgresql/14/main/pg_hba.conf
```

#### 3. High Memory Usage
```bash
# Check memory
free -h
pm2 monit

# Reduce PM2 instances in ecosystem.config.js
# instances: 1  (instead of 2)

pm2 restart elglow-api
```

### Frontend Issues

#### 1. White Screen / Not Loading
```bash
# Check Nginx is serving files
sudo ls -la /var/www/elglow/frontend/

# Check Nginx config
sudo nginx -t

# Check browser console for errors
# Ensure API endpoint is correct in Flutter build
```

#### 2. API Calls Failing (CORS)
```bash
# Check backend CORS_ORIGIN in .env.production
nano /var/www/elglow/backend/.env.production

# Should match: https://elglow.yourdomain.com
# Restart backend after changes
pm2 restart elglow-api
```

#### 3. Old Version Cached
```bash
# Clear Nginx cache (if configured)
# Users need to hard refresh: Ctrl+Shift+R

# Or update Flutter app version in pubspec.yaml
# and rebuild
```

### SSL Issues

#### 1. Certificate Expired
```bash
# Renew manually
sudo certbot renew

# Check expiry
sudo certbot certificates
```

#### 2. Mixed Content Errors
- Ensure all API calls use `https://`
- Check Flutter app's `api_client.dart` uses `https://`

---

## Performance Optimization

### 1. Enable HTTP/2 in Nginx
```bash
sudo nano /etc/nginx/sites-available/elglow-frontend

# Change:
# listen 443 ssl;
# To:
listen 443 ssl http2;

sudo nginx -t && sudo systemctl reload nginx
```

### 2. Database Indexing
```sql
-- Connect to database
sudo -u postgres psql elglow

-- Add indexes on frequently queried columns
CREATE INDEX idx_sales_salon_created ON sales(salon_id, created_at);
CREATE INDEX idx_expenses_salon_created ON expenses(salon_id, created_at);
CREATE INDEX idx_purchases_salon_created ON purchases(salon_id, created_at);

-- Check query performance
EXPLAIN ANALYZE SELECT * FROM sales WHERE salon_id = 1 ORDER BY created_at DESC LIMIT 20;
```

### 3. PM2 Cluster Mode
Already configured in `ecosystem.config.js` with 2 instances. Adjust based on CPU cores:
```bash
# Check CPU cores
nproc

# Update instances in ecosystem.config.js
# instances: 'max'  // Uses all CPU cores
```

---

## Quick Reference

### Essential Commands
```bash
# Backend
pm2 restart elglow-api
pm2 logs elglow-api
pm2 monit

# Nginx
sudo systemctl reload nginx
sudo nginx -t
sudo tail -f /var/log/nginx/error.log

# Database
sudo -u postgres psql elglow
/usr/local/bin/backup-elglow.sh

# SSL
sudo certbot renew
sudo certbot certificates

# System
sudo ufw status
htop
df -h
```

### Important File Locations
```
Backend:        /var/www/elglow/backend/
Frontend:       /var/www/elglow/frontend/
Backend Env:    /var/www/elglow/backend/.env.production
Nginx API:      /etc/nginx/sites-available/elglow-api
Nginx Frontend: /etc/nginx/sites-available/elglow-frontend
Backups:        /var/backups/elglow/
Logs (PM2):     /var/www/elglow/backend/logs/
Logs (Nginx):   /var/log/nginx/
```

---

## Support Checklist

Before going live, verify:

- [ ] Domain DNS is pointing to server IP
- [ ] PostgreSQL database created and accessible
- [ ] Backend `.env.production` configured with strong secrets
- [ ] Backend builds without errors
- [ ] Frontend built with production API endpoint
- [ ] Nginx configs tested (`sudo nginx -t`)
- [ ] SSL certificates obtained and auto-renewal enabled
- [ ] PM2 running and saved (`pm2 list`, `pm2 save`)
- [ ] PM2 startup script enabled
- [ ] Firewall (UFW) enabled with proper rules
- [ ] Database backups automated
- [ ] API accessible via `https://api.elglow.yourdomain.com/salons/health`
- [ ] Frontend accessible via `https://elglow.yourdomain.com`
- [ ] Test user registration and login
- [ ] Test creating sales, expenses, purchases
- [ ] Monitor logs for first 24 hours

---

## Additional Resources

- [NestJS Deployment](https://docs.nestjs.com/faq/deployment)
- [Flutter Web Deployment](https://docs.flutter.dev/deployment/web)
- [Nginx Documentation](https://nginx.org/en/docs/)
- [PM2 Documentation](https://pm2.keymetrics.io/docs/usage/quick-start/)
- [Certbot Documentation](https://certbot.eff.org/instructions)
- [PostgreSQL Security](https://www.postgresql.org/docs/current/auth-pg-hba-conf.html)

---

**Last Updated:** February 2026  
**Version:** 1.0  
**Application:** ElGlow Salon Management System
