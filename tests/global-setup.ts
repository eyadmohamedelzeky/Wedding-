import { execSync } from 'node:child_process';
import path from 'node:path';

/** Create a fresh schema in the test database before the suite runs. */
export default function setup(): void {
  const root = path.resolve(__dirname, '..');
  const dbPath = path.resolve(root, 'prisma', 'test.db');
  execSync('npx prisma db push --force-reset --skip-generate', {
    cwd: root,
    env: { ...process.env, DATABASE_URL: `file:${dbPath}` },
    stdio: 'pipe',
  });
}
