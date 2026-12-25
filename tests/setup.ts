import path from 'node:path';

/**
 * Test environment. Must run before any module imports src/db/client, which reads
 * DATABASE_URL at import time. Tests use their own SQLite file so `npm test` never
 * touches the demo database.
 */
process.env.NODE_ENV = 'test';
process.env.JWT_SECRET = 'test-only-secret';
process.env.DATABASE_URL = `file:${path.resolve(__dirname, '..', 'prisma', 'test.db')}`;
