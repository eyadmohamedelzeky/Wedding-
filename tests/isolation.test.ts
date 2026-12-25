import request from 'supertest';
import { beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { prisma } from '../src/db/client';
import { tenantScope } from '../src/db/scope';
import { MissingTenantContextError } from '../src/lib/errors';
import { buildWorld, resetDatabase, type World } from './fixtures';

const app = createApp();
const auth = (token: string) => ({ Authorization: `Bearer ${token}` });

let w: World;

beforeAll(async () => {
  await resetDatabase();
  w = await buildWorld();
});

describe('public catalogue', () => {
  it('lists only halls of approved tenants with a live subscription', async () => {
    const res = await request(app).get('/api/public/halls');
    expect(res.status).toBe(200);
    const names = res.body.items.map((item: { name: string }) => item.name);

    expect(names).toContain('Alpha Main Hall');
    expect(names).toContain('Beta Grand Hall');
    expect(names).not.toContain('Pending Hall');
    expect(names).not.toContain('Suspended Hall');
    expect(names).not.toContain('Expired Hall');
    expect(names).not.toContain('Alpha Small Hall'); // draft
  });

  it('returns 404 for a hall whose tenant is not public', async () => {
    for (const id of [w.halls.pendingHall.id, w.halls.suspendedHall.id, w.halls.expiredHall.id]) {
      const res = await request(app).get(`/api/public/halls/${id}`);
      expect(res.status).toBe(404);
    }
  });
});

describe('tenant isolation: reads', () => {
  it('tenant A only ever lists its own halls', async () => {
    const res = await request(app).get(`/api/tenants/${w.tenants.a.id}/halls`).set(auth(w.tokens.ownerA));
    expect(res.status).toBe(200);
    const ids = res.body.halls.map((hall: { id: string }) => hall.id);
    expect(ids).toContain(w.halls.aHall1.id);
    expect(ids).not.toContain(w.halls.bHall1.id);
    expect(res.body.halls.every((hall: { tenantId: string }) => hall.tenantId === w.tenants.a.id)).toBe(true);
  });

  it('never leaks another tenant through list endpoints', async () => {
    const [bookings, customers, packages, services, offers, members] = await Promise.all([
      request(app).get(`/api/tenants/${w.tenants.a.id}/bookings`).set(auth(w.tokens.ownerA)),
      request(app).get(`/api/tenants/${w.tenants.a.id}/customers`).set(auth(w.tokens.ownerA)),
      request(app).get(`/api/tenants/${w.tenants.a.id}/packages`).set(auth(w.tokens.ownerA)),
      request(app).get(`/api/tenants/${w.tenants.a.id}/services`).set(auth(w.tokens.ownerA)),
      request(app).get(`/api/tenants/${w.tenants.a.id}/offers`).set(auth(w.tokens.ownerA)),
      request(app).get(`/api/tenants/${w.tenants.a.id}/members`).set(auth(w.tokens.ownerA)),
    ]);

    for (const res of [bookings, customers, packages, services, offers]) {
      expect(res.status).toBe(200);
    }
    const bookingIds = bookings.body.bookings.map((b: { id: string }) => b.id);
    expect(bookingIds).toContain(w.bookings.aBooking.id);
    expect(bookingIds).not.toContain(w.bookings.bBooking.id);

    const customerIds = customers.body.customers.map((c: { id: string }) => c.id);
    expect(customerIds).toContain(w.customers.aCustomer.id);
    expect(customerIds).not.toContain(w.customers.bCustomer.id);

    expect(packages.body.packages.map((p: { id: string }) => p.id)).not.toContain(w.packages.bPackage.id);
    expect(services.body.services.map((s: { id: string }) => s.id)).not.toContain(w.services.bService.id);
    expect(offers.body.offers.map((o: { id: string }) => o.id)).not.toContain(w.offers.bOffer.id);
    expect(members.body.members.every((m: { email: string }) => m.email !== 'owner-b@test.local')).toBe(true);
  });

  it('returns 404 (not 403 with data) when tenant A addresses a tenant B resource id', async () => {
    // Every request is otherwise valid, so the only reason for a failure is that the
    // row is not inside tenant A.
    const cases: [string, string, Record<string, unknown>][] = [
      ['get', `/api/tenants/${w.tenants.a.id}/halls/${w.halls.bHall1.id}`, {}],
      ['patch', `/api/tenants/${w.tenants.a.id}/halls/${w.halls.bHall1.id}`, { name: 'Hijacked' }],
      ['delete', `/api/tenants/${w.tenants.a.id}/halls/${w.halls.bHall1.id}`, {}],
      ['get', `/api/tenants/${w.tenants.a.id}/bookings/${w.bookings.bBooking.id}`, {}],
      ['get', `/api/tenants/${w.tenants.a.id}/packages/${w.packages.bPackage.id}`, {}],
      ['delete', `/api/tenants/${w.tenants.a.id}/services/${w.services.bService.id}`, {}],
      ['delete', `/api/tenants/${w.tenants.a.id}/offers/${w.offers.bOffer.id}`, {}],
      ['patch', `/api/tenants/${w.tenants.a.id}/customers/${w.customers.bCustomer.id}`, { name: 'Hijacked' }],
      ['patch', `/api/tenants/${w.tenants.a.id}/bookings/${w.bookings.bBooking.id}/status`, { status: 'cancelled' }],
      ['post', `/api/tenants/${w.tenants.a.id}/halls/${w.halls.bHall1.id}/publish`, { status: 'published' }],
    ];

    for (const [method, url, payload] of cases) {
      const res = await (request(app) as any)[method](url).set(auth(w.tokens.ownerA)).send(payload);
      expect(res.status, `${method.toUpperCase()} ${url}`).toBe(404);
      expect(res.body.error.code).toBe('NOT_FOUND');
      // the generic message must not reveal that the row exists elsewhere
      expect(res.body.error.message).toBe('Resource not found');
    }
  });

  it('does not mutate tenant B data through a cross-tenant write attempt', async () => {
    const before = await prisma.hall.findUniqueOrThrow({ where: { id: w.halls.bHall1.id } });

    await request(app)
      .patch(`/api/tenants/${w.tenants.a.id}/halls/${w.halls.bHall1.id}`)
      .set(auth(w.tokens.ownerA))
      .send({ name: 'Hijacked' });
    await request(app)
      .delete(`/api/tenants/${w.tenants.a.id}/halls/${w.halls.bHall1.id}`)
      .set(auth(w.tokens.ownerA));
    await request(app)
      .patch(`/api/tenants/${w.tenants.a.id}/bookings/${w.bookings.bBooking.id}/status`)
      .set(auth(w.tokens.ownerA))
      .send({ status: 'cancelled' });

    const after = await prisma.hall.findUniqueOrThrow({ where: { id: w.halls.bHall1.id } });
    const booking = await prisma.booking.findUniqueOrThrow({ where: { id: w.bookings.bBooking.id } });
    expect(after.name).toBe(before.name);
    expect(after.status).toBe('published');
    expect(booking.status).toBe('confirmed');
  });

  it('keeps tenant settings separate', async () => {
    const res = await request(app)
      .patch(`/api/tenants/${w.tenants.a.id}/settings`)
      .set(auth(w.tokens.ownerA))
      .send({ settings: { cancellationPolicy: 'Alpha policy' } });
    expect(res.status).toBe(200);

    const b = await prisma.tenant.findUniqueOrThrow({ where: { id: w.tenants.b.id } });
    expect(JSON.parse(b.settings).cancellationPolicy).toBeUndefined();
  });

  it('refuses to serve a tenant to a user who is not a member', async () => {
    const res = await request(app).get(`/api/tenants/${w.tenants.b.id}/halls`).set(auth(w.tokens.ownerA));
    expect(res.status).toBe(403);
    expect(res.body.error.code).toBe('NOT_A_MEMBER');
    expect(res.body.halls).toBeUndefined();
  });

  it('requires authentication for tenant routes', async () => {
    const res = await request(app).get(`/api/tenants/${w.tenants.a.id}/halls`);
    expect(res.status).toBe(401);
  });
});

describe('data layer refuses unscoped access', () => {
  it('throws when tenant context is missing', () => {
    expect(() => tenantScope(undefined)).toThrow(MissingTenantContextError);
    expect(() => tenantScope('')).toThrow(MissingTenantContextError);
    expect(() => tenantScope('   ')).toThrow(MissingTenantContextError);
  });

  it('overrides a caller-supplied tenantId instead of trusting it', async () => {
    const scope = tenantScope(w.tenants.a.id);
    // A caller trying to widen the scope to tenant B still only sees tenant A rows.
    const rows = await scope.hall.findMany({ where: { tenantId: w.tenants.b.id } });
    expect(rows.length).toBeGreaterThan(0);
    expect(rows.every((row: { tenantId: string }) => row.tenantId === w.tenants.a.id)).toBe(true);
  });

  it('cannot update a row that belongs to another tenant', async () => {
    const scope = tenantScope(w.tenants.a.id);
    await expect(scope.hall.update({ where: { id: w.halls.bHall1.id }, data: { name: 'x' } })).rejects.toThrow(
      'Resource not found',
    );
  });
});

describe('customers book across tenants with one account', () => {
  const date = (days: number) => new Date(Date.now() + days * 24 * 60 * 60 * 1000).toISOString();

  it('books a hall at tenant A and a hall at tenant B with the same login', async () => {
    const first = await request(app)
      .post('/api/public/bookings')
      .set(auth(w.tokens.customer))
      .send({ hallId: w.halls.aHall1.id, eventDate: date(30), guestCount: 150 });

    expect(first.status).toBe(201);
    expect(first.body.booking.tenantId).toBe(w.tenants.a.id);
    // 10% live offer on the hall, priced server-side
    expect(first.body.booking.totalCents).toBe(900000);

    const second = await request(app)
      .post('/api/public/bookings')
      .set(auth(w.tokens.customer))
      .send({ hallId: w.halls.bHall1.id, eventDate: date(30), guestCount: 150 });

    expect(second.status).toBe(201);
    expect(second.body.booking.tenantId).toBe(w.tenants.b.id);
    expect(second.body.booking.totalCents).toBe(1600000);
  });

  it('gives each tenant its own customer record for the same person', async () => {
    const a = await request(app).get(`/api/tenants/${w.tenants.a.id}/customers`).set(auth(w.tokens.ownerA));
    const b = await request(app).get(`/api/tenants/${w.tenants.b.id}/customers`).set(auth(w.tokens.ownerB));

    const aRows = a.body.customers.filter((c: { email: string }) => c.email === 'customer@test.local');
    const bRows = b.body.customers.filter((c: { email: string }) => c.email === 'customer@test.local');
    expect(aRows).toHaveLength(1);
    expect(bRows).toHaveLength(1);
    expect(aRows[0].id).not.toBe(bRows[0].id);
    expect(aRows[0].tenantId).toBe(w.tenants.a.id);
    expect(bRows[0].tenantId).toBe(w.tenants.b.id);
  });

  it('rejects a double booking of the same hall and date', async () => {
    const when = date(31);
    const first = await request(app)
      .post('/api/public/bookings')
      .set(auth(w.tokens.customer))
      .send({ hallId: w.halls.aHall1.id, eventDate: when, guestCount: 100 });
    expect(first.status).toBe(201);

    const second = await request(app)
      .post('/api/public/bookings')
      .set(auth(w.tokens.customer))
      .send({ hallId: w.halls.aHall1.id, eventDate: when, guestCount: 100 });
    expect(second.status).toBe(409);
    expect(second.body.error.code).toBe('DATE_UNAVAILABLE');
  });

  it('rejects a party larger than the hall capacity', async () => {
    const res = await request(app)
      .post('/api/public/bookings')
      .set(auth(w.tokens.customer))
      .send({ hallId: w.halls.aHall1.id, eventDate: date(45), guestCount: 1000 });
    expect(res.status).toBe(422);
  });
});
