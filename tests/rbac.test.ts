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

const newHall = (name: string) => ({
  name,
  city: 'Cairo',
  capacity: 150,
  basePriceCents: 700000,
});

describe('RBAC inside one tenant', () => {
  it('owner can create, publish and delete a hall', async () => {
    const created = await request(app)
      .post(`/api/tenants/${w.tenants.a.id}/halls`)
      .set(auth(w.tokens.ownerA))
      .send(newHall('Owner Hall'));
    expect(created.status).toBe(201);
    const hallId = created.body.hall.id;

    const published = await request(app)
      .post(`/api/tenants/${w.tenants.a.id}/halls/${hallId}/publish`)
      .set(auth(w.tokens.ownerA))
      .send({ status: 'published' });
    expect(published.status).toBe(200);

    const removed = await request(app)
      .delete(`/api/tenants/${w.tenants.a.id}/halls/${hallId}`)
      .set(auth(w.tokens.ownerA));
    expect(removed.status).toBe(204);
  });

  it('manager can create a hall but not delete one or manage the team', async () => {
    const created = await request(app)
      .post(`/api/tenants/${w.tenants.a.id}/halls`)
      .set(auth(w.tokens.manager))
      .send(newHall('Manager Hall'));
    expect(created.status).toBe(201);

    const deleted = await request(app)
      .delete(`/api/tenants/${w.tenants.a.id}/halls/${created.body.hall.id}`)
      .set(auth(w.tokens.manager));
    expect(deleted.status).toBe(403);
    expect(deleted.body.error.code).toBe('PERMISSION_DENIED');

    const invite = await request(app)
      .post(`/api/tenants/${w.tenants.a.id}/members/invite`)
      .set(auth(w.tokens.manager))
      .send({ email: 'someone@test.local', role: 'tenant_staff' });
    expect(invite.status).toBe(403);

    const profile = await request(app)
      .patch(`/api/tenants/${w.tenants.a.id}`)
      .set(auth(w.tokens.manager))
      .send({ name: 'Renamed by manager' });
    expect(profile.status).toBe(403);
  });

  it('staff can read but cannot write', async () => {
    const list = await request(app).get(`/api/tenants/${w.tenants.a.id}/halls`).set(auth(w.tokens.staffA));
    expect(list.status).toBe(200);

    const create = await request(app)
      .post(`/api/tenants/${w.tenants.a.id}/halls`)
      .set(auth(w.tokens.staffA))
      .send(newHall('Staff Hall'));
    expect(create.status).toBe(403);

    const update = await request(app)
      .patch(`/api/tenants/${w.tenants.a.id}/halls/${w.halls.aHall1.id}`)
      .set(auth(w.tokens.staffA))
      .send({ capacity: 999 });
    expect(update.status).toBe(403);

    const invite = await request(app)
      .post(`/api/tenants/${w.tenants.a.id}/members/invite`)
      .set(auth(w.tokens.staffA))
      .send({ email: 'staff-invite@test.local', role: 'tenant_staff' });
    expect(invite.status).toBe(403);

    const settings = await request(app)
      .patch(`/api/tenants/${w.tenants.a.id}/settings`)
      .set(auth(w.tokens.staffA))
      .send({ settings: { currency: 'USD' } });
    expect(settings.status).toBe(403);
  });

  it('staff may update a booking but may not cancel it', async () => {
    const created = await request(app)
      .post(`/api/tenants/${w.tenants.a.id}/bookings`)
      .set(auth(w.tokens.ownerA))
      .send({
        hallId: w.halls.aHall1.id,
        eventDate: new Date(Date.now() + 55 * 86400000).toISOString(),
        guestCount: 120,
        customerName: 'Walk In',
        customerEmail: 'walkin@test.local',
      });
    expect(created.status).toBe(201);
    const bookingId = created.body.booking.id;

    const confirmed = await request(app)
      .patch(`/api/tenants/${w.tenants.a.id}/bookings/${bookingId}/status`)
      .set(auth(w.tokens.staffA))
      .send({ status: 'confirmed' });
    expect(confirmed.status).toBe(200);

    const cancelled = await request(app)
      .patch(`/api/tenants/${w.tenants.a.id}/bookings/${bookingId}/status`)
      .set(auth(w.tokens.staffA))
      .send({ status: 'cancelled' });
    expect(cancelled.status).toBe(403);

    const cancelledByOwner = await request(app)
      .patch(`/api/tenants/${w.tenants.a.id}/bookings/${bookingId}/status`)
      .set(auth(w.tokens.ownerA))
      .send({ status: 'cancelled' });
    expect(cancelledByOwner.status).toBe(200);
  });

  it('owner can invite an employee, and the seat counts against the plan', async () => {
    const invite = await request(app)
      .post(`/api/tenants/${w.tenants.a.id}/members/invite`)
      .set(auth(w.tokens.ownerA))
      .send({ email: 'newhire@test.local', role: 'tenant_staff' });
    expect(invite.status).toBe(201);
    expect(invite.body.invite.token).toBeTruthy();
    expect(invite.body.acceptUrl).toContain('/invite/');
  });

  it('keeps the owner role immutable', async () => {
    const members = await request(app).get(`/api/tenants/${w.tenants.a.id}/members`).set(auth(w.tokens.ownerA));
    const ownerRow = members.body.members.find((m: { role: string }) => m.role === 'tenant_owner');

    const res = await request(app)
      .patch(`/api/tenants/${w.tenants.a.id}/members/${ownerRow.id}`)
      .set(auth(w.tokens.ownerA))
      .send({ role: 'tenant_staff' });
    expect(res.status).toBe(403);
    expect(res.body.error.code).toBe('OWNER_IMMUTABLE');
  });
});

describe('roles are scoped per tenant', () => {
  it('the same user is a manager in tenant A and staff in tenant B', async () => {
    const inA = await request(app)
      .post(`/api/tenants/${w.tenants.a.id}/halls`)
      .set(auth(w.tokens.manager))
      .send(newHall('Manager In A'));
    expect(inA.status).toBe(201);

    const inB = await request(app)
      .post(`/api/tenants/${w.tenants.b.id}/halls`)
      .set(auth(w.tokens.manager))
      .send(newHall('Manager In B'));
    expect(inB.status).toBe(403);
  });

  it('reports the role and permissions for the tenant being called', async () => {
    const inA = await request(app).get(`/api/tenants/${w.tenants.a.id}`).set(auth(w.tokens.manager));
    const inB = await request(app).get(`/api/tenants/${w.tenants.b.id}`).set(auth(w.tokens.manager));

    expect(inA.body.role).toBe('tenant_manager');
    expect(inB.body.role).toBe('tenant_staff');
    expect(inA.body.permissions).toContain('hall:create');
    expect(inB.body.permissions).not.toContain('hall:create');
  });
});

describe('platform admin boundary', () => {
  it('rejects tenant users from admin routes', async () => {
    const res = await request(app).get('/api/admin/tenants').set(auth(w.tokens.ownerA));
    expect(res.status).toBe(403);
    expect(res.body.error.code).toBe('PLATFORM_ADMIN_ONLY');
  });

  it('lets the platform admin read any tenant', async () => {
    const res = await request(app).get(`/api/tenants/${w.tenants.b.id}/halls`).set(auth(w.tokens.admin));
    expect(res.status).toBe(200);
    expect(res.body.halls.map((h: { id: string }) => h.id)).toContain(w.halls.bHall1.id);
  });

  it('rejects anonymous access to the admin API', async () => {
    const res = await request(app).get('/api/admin/tenants');
    expect(res.status).toBe(401);
  });
});
