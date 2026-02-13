# ElGlow - Salon Management System

A modern, feminine-themed salon management application built with Flutter and NestJS.

## Features

- 💅 **Sales Tracking** - Record and manage service sales with detailed information
- 💰 **Expense Management** - Track business expenses by category
- 🛒 **Purchase Tracking** - Monitor inventory and product purchases
- 📊 **Reports & Analytics** - Daily, weekly, and monthly profit summaries
- 📈 **Service Performance** - Visual charts showing popular and profitable services
- 🎨 **Beautiful UI** - Pink, lavender, rose, and charcoal gray color palette
- 🔐 **Authentication** - Secure user registration and login with JWT
- 📱 **Responsive** - Works on desktop, tablet, and mobile

## Tech Stack

### Frontend
- **Flutter** 3.x - Cross-platform UI framework
- **go_router** - Declarative routing
- **Provider** - State management
- **fl_chart** - Data visualization
- **google_fonts** - Custom typography

### Backend
- **NestJS** - Progressive Node.js framework
- **TypeORM** - Database ORM
- **PostgreSQL** - Relational database
- **JWT** - Authentication
- **bcrypt** - Password hashing

## Project Structure

```
ElGlow/
├── app/                    # Flutter frontend
│   ├── lib/
│   │   ├── core/          # Core utilities, theme, API client
│   │   └── features/      # Feature modules (auth, sales, etc.)
│   └── pubspec.yaml
├── backend/               # NestJS backend
│   ├── src/
│   │   ├── auth/         # Authentication module
│   │   ├── salons/       # Salons module
│   │   ├── sales/        # Sales module
│   │   ├── expenses/     # Expenses module
│   │   ├── purchases/    # Purchases module
│   │   └── reports/      # Reports & analytics module
│   ├── .env.example      # Environment variables template
│   └── package.json
├── DEPLOYMENT.md          # Comprehensive deployment guide
├── DEPLOY_QUICK_START.md  # Quick deployment guide
└── deploy.sh              # Automated deployment script
```

## Quick Start (Development)

### Prerequisites
- Node.js 18+
- Flutter SDK 3.x
- PostgreSQL 14+

### Backend Setup

1. Navigate to backend directory:
```bash
cd backend
```

2. Install dependencies:
```bash
npm install
```

3. Create `.env` file:
```bash
cp .env.example .env
# Edit .env with your database credentials
```

4. Start PostgreSQL and create database:
```bash
createdb elglow
```

5. Run the backend:
```bash
npm run start:dev
```

Backend will run on `http://localhost:9000`

### Frontend Setup

1. Navigate to app directory:
```bash
cd app
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run -d chrome  # For web
# or
flutter run            # For mobile/desktop
```

## API Endpoints

### Authentication
- `POST /auth/register` - Register new user
- `POST /auth/login` - Login user

### Salons
- `GET /salons/me` - Get current salon

### Sales
- `GET /sales` - List sales (with pagination & filters)
- `POST /sales` - Create sale
- `GET /sales/:id` - Get sale details
- `DELETE /sales/:id` - Delete sale

### Expenses
- `GET /expenses` - List expenses (with pagination & filters)
- `POST /expenses` - Create expense
- `GET /expenses/:id` - Get expense details
- `DELETE /expenses/:id` - Delete expense

### Purchases
- `GET /purchases` - List purchases (with pagination & filters)
- `POST /purchases` - Create purchase
- `GET /purchases/:id` - Get purchase details
- `DELETE /purchases/:id` - Delete purchase

### Reports
- `GET /reports/home` - Home dashboard summary
- `GET /reports/services` - Service performance stats
- `GET /reports/profit/daily` - Daily profit
- `GET /reports/profit/weekly` - Weekly profit
- `GET /reports/profit/monthly` - Monthly profit

### Categories
- `GET /services` - List services
- `POST /services` - Create service
- `GET /categories` - List categories
- `POST /categories` - Create category

## Deployment

### Production Deployment

See **[DEPLOYMENT.md](DEPLOYMENT.md)** for comprehensive deployment instructions including:
- Server setup and prerequisites
- Database configuration
- Backend deployment with PM2
- Frontend build and deployment
- Nginx configuration
- SSL setup with Certbot
- Security hardening
- Backup strategies

### Quick Deployment

For a faster setup, see **[DEPLOY_QUICK_START.md](DEPLOY_QUICK_START.md)** or use the automated script:

```bash
chmod +x deploy.sh
./deploy.sh
```

## Environment Variables

### Backend (.env)

```env
DB_HOST=localhost
DB_PORT=5432
DB_USERNAME=your_db_user
DB_PASSWORD=your_db_password
DB_DATABASE=elglow

JWT_SECRET=your_jwt_secret_min_32_chars

NODE_ENV=development
PORT=9000
CORS_ORIGIN=http://localhost:3000
```

See `backend/.env.example` for full list.

## Color Palette

ElGlow uses a feminine color scheme:

- **Primary Pink**: `#FBA0E3`
- **Light Pink**: `#FDD7F4`
- **Dark Pink**: `#F670D8`
- **Lavender**: `#B39DDB`
- **Light Lavender**: `#E1BEE7`
- **Charcoal Gray**: `#3E3E3E` (text)
- **Medium Gray**: `#757575` (secondary text)

## Features in Detail

### Sales Management
- Record service sales with customer names
- Track payment methods (cash, card, mobile money)
- Filter by date ranges
- Pagination for large datasets

### Expense Tracking
- Categorize business expenses
- Date-based filtering
- Running totals and summaries

### Purchase Management
- Track inventory purchases
- Monitor supply costs
- Purchase history

### Reports & Analytics
- Daily, weekly, monthly profit views
- Service performance charts
- Revenue vs expenses comparison
- Top performing services

### Date Filtering
- All time
- Today
- This week
- This month
- Custom date range

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or contributions, please contact the development team or create an issue in the repository.

## Version

**Current Version:** 1.0.0  
**Last Updated:** February 2026

---

Built with ❤️ for salon owners
