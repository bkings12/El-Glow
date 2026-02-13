import { TypeOrmModuleOptions } from '@nestjs/typeorm';

interface ParsedDbUrl {
  host: string;
  port: number;
  username: string;
  password: string;
  database: string;
}

function parseDatabaseUrl(url: string): ParsedDbUrl | null {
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
    return null;
  }
}

export const getDatabaseConfig = (): TypeOrmModuleOptions => {
  const url = process.env.DATABASE_URL;
  const fromUrl = url ? parseDatabaseUrl(url) : null;
  return {
    type: 'postgres',
    host: process.env.DB_HOST || fromUrl?.host || 'localhost',
    port: parseInt(process.env.DB_PORT || String(fromUrl?.port ?? '5432'), 10),
    username: process.env.DB_USERNAME || fromUrl?.username || 'postgres',
    password: process.env.DB_PASSWORD || fromUrl?.password || 'postgres',
    database: process.env.DB_DATABASE || fromUrl?.database || 'salon_management',
    autoLoadEntities: true,
    synchronize: process.env.NODE_ENV === 'development' && process.env.DB_SYNC === 'true',
    logging: process.env.NODE_ENV === 'development',
  };
};
