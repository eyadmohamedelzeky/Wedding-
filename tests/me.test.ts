import request from 'supertest';
import { beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { buildWorld, resetDatabase, type World } from './fixtures';

const app = createApp();
const cookie = (token: string) => `whs_token=${token}`;

let w: World;

beforeAll(async () => {
  await resetDatabase();
  w = await buildWorld();
});

describe('GET /api/me/bookings', () => {
  it('returns the signed-in customer bookings from every business, in one list', async () => {
    const res = await request(app).get('/api/me/bookings').set('Cookie', cookie(w.tokens.customer));
    expect(res.status).toBe(200);
    const ids = res.body.bookings.map((b: { id: string }) => b.id);
    expect(ids).toContain(w.bookings.aBooking.id);
    expect(ids).toContain(w.bookings.bBooking.id);

    const tenants = res.body.bookings.map((b: { tenantId: string }) => b.tenantId);
    expect(new Set(tenants).size).toBe(2);

    const first = res.body.bookings[0];
    expect(first.tenant.name).toBeTruthy();
    expect(first.hall.name).toBeTruthy();
    expect(typeof first.totalCents).toBe('number');
  });

  it('never returns another person bookings', async () => {
    const res = await request(app).get('/api/me/bookings').set('Cookie', cookie(w.tokens.ownerA));
    expect(res.status).toBe(200);
    const ids = res.body.bookings.map((b: { id: string }) => b.id);
    expect(ids).not.toContain(w.bookings.aBooking.id);
    expect(ids).not.toContain(w.bookings.bBooking.id);
  });

  it('requires a session', async () => {
    const res = await request(app).get('/api/me/bookings');
    expect(res.status).toBe(401);
  });
});
