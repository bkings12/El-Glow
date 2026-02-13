import { DataSource } from 'typeorm';

// Load .env when running migrations via ts-node
try {
  require('dotenv').config();
} catch {
  // dotenv optional
}

function getDbConfig() {
  const url = process.env.DATABASE_URL;
  if (url) {
    try {
      const u = new URL(url);
      return {
        host: u.hostname,
        port: parseInt(u.port || '5432', 10),
        username: u.username,
        password: u.password,
        database: u.pathname.replace(/^\//, '') || 'salon_management',
      };
    } catch {
      // fall through to env vars
    }
  }
  return {
    host: process.env.DB_HOST || 'localhost',
    port: parseInt(process.env.DB_PORT || '5432', 10),
    username: process.env.DB_USERNAME || 'postgres',
    password: process.env.DB_PASSWORD || 'postgres',
    database: process.env.DB_DATABASE || 'salon_management',
  };
}

const db = getDbConfig();

export const AppDataSource = new DataSource({
  type: 'postgres',
  ...db,
  entities: [__dirname + '/../**/*.entity{.ts,.js}'],
  migrations: [__dirname + '/../migrations/*{.ts,.js}'],
  synchronize: false,
  logging: process.env.NODE_ENV === 'development',
});
