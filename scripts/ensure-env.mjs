#!/usr/bin/env node
/**
 * Create .env from .env.example when it is missing, so a fresh clone can run
 * `npm run setup` with no manual step. Never overwrites an existing .env.
 */
import { copyFileSync, existsSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const envPath = resolve(root, '.env');
const examplePath = resolve(root, '.env.example');

if (existsSync(envPath)) {
  process.exit(0);
}
if (!existsSync(examplePath)) {
  console.error('Missing .env and .env.example');
  process.exit(1);
}
copyFileSync(examplePath, envPath);
console.log('Created .env from .env.example (SQLite, dev defaults).');
