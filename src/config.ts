import 'dotenv/config';

const nodeEnv = process.env.NODE_ENV ?? 'development';
const jwtSecret = process.env.JWT_SECRET ?? 'dev-insecure-secret-change-me';

if (nodeEnv === 'production' && !process.env.JWT_SECRET) {
  throw new Error('JWT_SECRET must be set when NODE_ENV=production');
}

export const config = {
  /** Who may call the API from a browser. `*` in development. */
  corsOrigin: process.env.CORS_ORIGIN ?? '*',
  nodeEnv,
  isProd: nodeEnv === 'production',
  isTest: nodeEnv === 'test',
  port: Number(process.env.PORT ?? 3000),
  jwtSecret,
  databaseUrl: process.env.DATABASE_URL ?? 'file:./dev.db',
  tokenTtlSeconds: 60 * 60 * 12,
  cookieName: 'whs_token',
  currency: process.env.CURRENCY ?? 'EGP',
  /** Password shared by the seeded demo accounts; shown on the login page. */
  demoPassword: process.env.DEMO_PASSWORD ?? 'Password123!',
};

export type AppConfig = typeof config;
