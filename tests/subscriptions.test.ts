import request from 'supertest';
import { beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { buildWorld, resetDatabase, type World } from './fixtures';

const app = createApp();
const auth = (token: string) => ({ Authorization: `Bearer ${token}` });

let w: World;

beforeAll(async () => {
  await resetDatabase();
  w = await buildWorld();
});

const inDays = (days: number) => new Date(Date.now() + days * 86400000).toISOString();

describe('plan gating on the Basic plan', () => {
  it('exposes the effective entitlements', async () => {
    const res = await request(app).get(`/api/tenants/${w.tenants.basic.id}/entitlements`).set(auth(w.tokens.ownerB));
    expect(res.status).toBe(200);
    expect(res.body.entitlements.planCode).toBe('basic');
    expect(res.body.entitlements.features).toContain('public_listing');
    expect(res.body.entitlements.features).not.toContain('offers');
    expect(res.body.entitlements.maxHalls).toBe(1);
  });

  it('blocks features the plan does not include', async () => {
    const offer = await request(app)
      .post(`/api/tenants/${w.tenants.basic.id}/offers`)
      .set(auth(w.tokens.ownerB))
      .send({ title: 'Basic offer', discountPercent: 10, startsAt: inDays(1), endsAt: inDays(10) });
    expect(offer.status).toBe(402);
    expect(offer.body.error.code).toBe('PLAN_LIMIT_REACHED');

    const analytics = await request(app)
      .get(`/api/tenants/${w.tenants.basic.id}/analytics`)
      .set(auth(w.tokens.ownerB));
    expect(analytics.status).toBe(402);

    const branding = await request(app)
      .patch(`/api/tenants/${w.tenants.basic.id}/settings`)
      .set(auth(w.tokens.ownerB))
      .send({ branding: { tagline: 'Nice' } });
    expect(branding.status).toBe(402);
  });

  it('enforces the hall limit of the plan', async () => {
    const res = await request(app)
      .post(`/api/tenants/${w.tenants.basic.id}/halls`)
      .set(auth(w.tokens.ownerB))
      .send({ name: 'Second Basic Hall', city: 'Cairo', capacity: 100, basePriceCents: 100000 });
    expect(res.status).toBe(402);
    expect(res.body.error.details.limit).toBe('maxHalls');
  });
});

describe('expired subscription', () => {
  it('reports no features and a lapsed subscription', async () => {
    const res = await request(app).get(`/api/tenants/${w.tenants.expired.id}/entitlements`).set(auth(w.tokens.ownerExpired));
    expect(res.status).toBe(200);
    expect(res.body.entitlements.isLive).toBe(false);
    expect(res.body.entitlements.subscriptionStatus).toBe('expired');
    expect(res.body.entitlements.features).toEqual([]);
  });

  it('blocks plan-gated features even though the tenant is approved', async () => {
    const offer = await request(app)
      .post(`/api/tenants/${w.tenants.expired.id}/offers`)
      .set(auth(w.tokens.ownerExpired))
      .send({ title: 'Expired offer', discountPercent: 10, startsAt: inDays(1), endsAt: inDays(10) });
    expect(offer.status).toBe(402);

    const analytics = await request(app)
      .get(`/api/tenants/${w.tenants.expired.id}/analytics`)
      .set(auth(w.tokens.ownerExpired));
    expect(analytics.status).toBe(402);
  });

  it('hides its halls and refuses public bookings', async () => {
    const list = await request(app).get('/api/public/halls');
    expect(list.body.items.map((h: { id: string }) => h.id)).not.toContain(w.halls.expiredHall.id);

    const booking = await request(app)
      .post('/api/public/bookings')
      .set(auth(w.tokens.customer))
      .send({ hallId: w.halls.expiredHall.id, eventDate: inDays(20), guestCount: 50 });
    expect(booking.status).toBe(404);
  });

  it('restores features when the platform admin renews the plan', async () => {
    const renew = await request(app)
      .post(`/api/admin/tenants/${w.tenants.expired.id}/subscription`)
      .set(auth(w.tokens.admin))
      .send({ planCode: 'professional', period: 'monthly', status: 'active' });
    expect(renew.status).toBe(200);

    const entitlements = await request(app)
      .get(`/api/tenants/${w.tenants.expired.id}/entitlements`)
      .set(auth(w.tokens.ownerExpired));
    expect(entitlements.body.entitlements.isLive).toBe(true);

    const offer = await request(app)
      .post(`/api/tenants/${w.tenants.expired.id}/offers`)
      .set(auth(w.tokens.ownerExpired))
      .send({ title: 'Back in business', discountPercent: 5, startsAt: inDays(1), endsAt: inDays(10) });
    expect(offer.status).toBe(201);

    const list = await request(app).get('/api/public/halls');
    expect(list.body.items.map((h: { id: string }) => h.id)).toContain(w.halls.expiredHall.id);
  });
});

describe('tenant lifecycle', () => {
  it('an unapproved tenant cannot serve public listings or take bookings', async () => {
    const list = await request(app).get('/api/public/halls');
    expect(list.body.items.map((h: { id: string }) => h.id)).not.toContain(w.halls.pendingHall.id);

    const booking = await request(app)
      .post('/api/public/bookings')
      .set(auth(w.tokens.customer))
      .send({ hallId: w.halls.pendingHall.id, eventDate: inDays(21), guestCount: 50 });
    expect(booking.status).toBe(404);
  });

  it('approving the tenant makes it public and bookable', async () => {
    const approve = await request(app)
      .post(`/api/admin/tenants/${w.tenants.pending.id}/approve`)
      .set(auth(w.tokens.admin))
      .send({});
    expect(approve.status).toBe(200);
    expect(approve.body.tenant.status).toBe('approved');

    const list = await request(app).get('/api/public/halls');
    expect(list.body.items.map((h: { id: string }) => h.id)).toContain(w.halls.pendingHall.id);

    const booking = await request(app)
      .post('/api/public/bookings')
      .set(auth(w.tokens.customer))
      .send({ hallId: w.halls.pendingHall.id, eventDate: inDays(21), guestCount: 50 });
    expect(booking.status).toBe(201);
    expect(booking.body.booking.tenantId).toBe(w.tenants.pending.id);
  });

  it('suspending a tenant removes it from the catalogue and stops bookings', async () => {
    await request(app).post(`/api/admin/tenants/${w.tenants.b.id}/suspend`).set(auth(w.tokens.admin)).send({});

    const list = await request(app).get('/api/public/halls');
    expect(list.body.items.map((h: { id: string }) => h.id)).not.toContain(w.halls.bHall1.id);

    const booking = await request(app)
      .post('/api/public/bookings')
      .set(auth(w.tokens.customer))
      .send({ hallId: w.halls.bHall1.id, eventDate: inDays(33), guestCount: 50 });
    expect(booking.status).toBe(404);

    await request(app).post(`/api/admin/tenants/${w.tenants.b.id}/activate`).set(auth(w.tokens.admin)).send({});
    const restored = await request(app).get('/api/public/halls');
    expect(restored.body.items.map((h: { id: string }) => h.id)).toContain(w.halls.bHall1.id);
  });

  it('exposes platform analytics and commission configuration', async () => {
    const analytics = await request(app).get('/api/admin/analytics').set(auth(w.tokens.admin));
    expect(analytics.status).toBe(200);
    expect(analytics.body.tenants.total).toBe(6);
    expect(analytics.body.bookings.gmvCents).toBeGreaterThan(0);
    expect(analytics.body.plans).toHaveLength(4);

    const commission = await request(app)
      .patch(`/api/admin/tenants/${w.tenants.b.id}/commission`)
      .set(auth(w.tokens.admin))
      .send({ commissionRate: 0.15 });
    expect(commission.status).toBe(200);
    expect(commission.body.tenant.commissionRate).toBe(0.15);
  });
});
