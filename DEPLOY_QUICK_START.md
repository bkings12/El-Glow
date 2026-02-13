# ElGlow - Quick Deployment Guide

Fast-track guide to get ElGlow live on your Ubuntu server.

---

## Prerequisites

- Ubuntu Server 20.04+ with sudo access
- Domain name with DNS pointing to your server
- SSH access to server

---

## Option 1: Automated Setup (Recommended)

### 1. Upload deployment script to server
```bash
# From your local machine
scp /home/bryan/ElGlow/deploy.sh user@your-server:~/
```

### 2. Run the script on server
```bash
ssh user@your-server
chmod +x deploy.sh
./deploy.sh
```

The script will:
- Install all dependencies (Node.js, PostgreSQL, Nginx, PM2)
- Create database and user
- Generate secure passwords and JWT secret
- Configure Nginx
- Setup application directories

### 3. Upload backend code
```bash
# From local machine
cd /home/bryan/ElGlow
scp -r backend/* user@your-server:/var/www/elglow/backend/
```

### 4. Build and start backend
```bash
# On server
cd /var/www/elglow/backend
npm install --production
npm run build
mkdir -p logs
pm2 start ecosystem.config.js
pm2 save
pm2 startup  # Follow the command it outputs
```

### 5. Build and upload Flutter app
```bash
# On local machine
cd /home/bryan/ElGlow/app

# Update API endpoint in lib/core/api/api_client.dart:
# static const String baseUrl = 'https://api.yourdomain.com';

flutter build web --release --web-renderer canvaskit

# Upload to server
scp -r build/web/* user@your-server:/var/www/elglow/frontend/
```

### 6. Setup SSL certificates
```bash
# On server
sudo apt install certbot python3-certbot-nginx
sudo certbot --nginx -d api.yourdomain.com
sudo certbot --nginx -d yourdomain.com
```

### 7. Verify deployment
```bash
# Check backend is running
pm2 status
pm2 logs elglow-api

# Visit your domain
# https://yourdomain.com
```

---

## Option 2: Manual Setup

Follow the detailed instructions in **DEPLOYMENT.md** for step-by-step manual setup.

---

## Post-Deployment Checklist

- [ ] Backend API accessible at `https://api.yourdomain.com`
- [ ] Frontend accessible at `https://yourdomain.com`
- [ ] Test user registration and login
- [ ] Test creating a sale, expense, and purchase
- [ ] Check PM2 logs for errors: `pm2 logs elglow-api`
- [ ] Setup daily database backups (see DEPLOYMENT.md)
- [ ] Configure firewall (UFW)
- [ ] Monitor application for 24 hours

---

## Essential Commands

```bash
# View application status
pm2 status
pm2 logs elglow-api

# Restart application
pm2 restart elglow-api

# Check Nginx
sudo nginx -t
sudo systemctl status nginx

# Database backup
/usr/local/bin/backup-elglow.sh

# View Nginx logs
sudo tail -f /var/log/nginx/error.log
```

---

## Updating the Application

### Backend Update
```bash
cd /var/www/elglow/backend
git pull origin main  # Or upload new files
npm install --production
npm run build
pm2 restart elglow-api
```

### Frontend Update
```bash
# On local machine
cd /home/bryan/ElGlow/app
flutter build web --release --web-renderer canvaskit
scp -r build/web/* user@your-server:/var/www/elglow/frontend/
```

---

## Troubleshooting

### Backend not responding
```bash
pm2 logs elglow-api --lines 50
pm2 restart elglow-api
```

### Database connection error
```bash
# Check credentials
cat /var/www/elglow/backend/.env.production

# Test database connection
psql -U elglow_user -d elglow -h localhost
```

### Frontend shows white screen
```bash
# Check files uploaded
ls -la /var/www/elglow/frontend/

# Check Nginx config
sudo nginx -t

# Hard refresh browser (Ctrl+Shift+R)
```

### SSL certificate issues
```bash
sudo certbot renew
sudo certbot certificates
```

---

## Important File Locations

```
Backend:           /var/www/elglow/backend/
Frontend:          /var/www/elglow/frontend/
Backend Config:    /var/www/elglow/backend/.env.production
Nginx API Config:  /etc/nginx/sites-available/elglow-api
Nginx Web Config:  /etc/nginx/sites-available/elglow-frontend
Backups:           /var/backups/elglow/
PM2 Logs:          /var/www/elglow/backend/logs/
```

---

## Support

For detailed documentation, see **DEPLOYMENT.md**

For environment variables, see **Environment Variables** section in DEPLOYMENT.md

For security hardening, see **Security Hardening** section in DEPLOYMENT.md

---

**Estimated deployment time:** 30-60 minutes (first time)  
**Estimated update time:** 5-10 minutes
