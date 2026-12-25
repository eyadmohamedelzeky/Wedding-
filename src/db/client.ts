import path from 'node:path';
import { PrismaClient } from '@prisma/client';
import { config } from '../config';

/**
 * Resolve a relative SQLite URL against <repo>/prisma, which is where the Prisma
 * CLI puts it (CLI paths are relative to schema.prisma). Doing it here keeps the
 * runtime and the CLI pointed at the same file no matter the working directory
 * of the compiled output.
 */
function resolveDatabaseUrl(url: string): string {
  if (!url.startsWith('file:')) return url;
  const raw = url.slice('file:'.length);
  if (path.isAbsolute(raw)) return url;
  return `file:${path.resolve(process.cwd(), 'prisma', raw.replace(/^\.\//, ''))}`;
}

export const prisma = new PrismaClient({
  datasources: { db: { url: resolveDatabaseUrl(config.databaseUrl) } },
  log: config.isProd ? ['error'] : [],
});

export async function disconnectDb(): Promise<void> {
  await prisma.$disconnect();
}
