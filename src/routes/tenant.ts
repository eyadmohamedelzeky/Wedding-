import { Router } from 'express';
import { listAuditLog, membershipsForUser } from '../db/platform';
import { asyncHandler } from '../lib/async';
import { entitlementsFor, hasFeature } from '../lib/entitlements';
import { ConflictError, ForbiddenError, NotFoundError, PlanLimitError, ValidationError } from '../lib/errors';
import { parseJsonArray, parseJsonObject, toJson } from '../lib/json';
import { requireAuth } from '../middleware/auth';
import { requireFeature } from '../middleware/features';
import { ensurePermission, requirePermission, scopeOf, tenantContext } from '../middleware/tenant';
import { permissionsFor } from '../rbac';
import {
  bookingCreateSchema,
  bookingStatusSchema,
  customerSchema,
  customerUpdateSchema,
  hallCreateSchema,
  hallUpdateSchema,
  inviteSchema,
  memberUpdateSchema,
  offerSchema,
  offerUpdateSchema,
  packageSchema,
  packageUpdateSchema,
  serviceSchema,
  serviceUpdateSchema,
  tenantSettingsSchema,
  tenantUpdateSchema,
} from '../http/schemas';
import { assertTransition, createStaffBooking } from '../services/booking';
import { inviteEmployee, slugify } from '../services/onboarding';

export const tenantRouter = Router();

const mapHall = (h: any) => ({ ...h, amenities: parseJsonArray(h.amenities) });
const mapPackage = (p: any) => ({ ...p, inclusions: parseJsonArray(p.inclusions) });
const mapTenant = (t: any) => ({
  ...t,
  branding: parseJsonObject(t.branding, {}),
  settings: parseJsonObject(t.settings, {}),
});

/** Tenants the caller can act in. No tenant context needed: it lists the caller's own memberships. */
tenantRouter.get(
  '/',
  requireAuth,
  asyncHandler(async (req, res) => {
    const memberships = await membershipsForUser(req.auth!.userId);
    res.json({
      tenants: memberships.map((m) => {
        const ent = entitlementsFor(m.tenant as any);
        return {
          id: m.tenant.id,
          name: m.tenant.name,
          slug: m.tenant.slug,
          status: m.tenant.status,
          role: m.role,
          membershipStatus: m.status,
          plan: ent.planCode,
          subscriptionStatus: ent.subscriptionStatus,
        };
      }),
    });
  }),
);

tenantRouter.use('/:tenantId', tenantContext);

tenantRouter.get(
  '/:tenantId',
  asyncHandler(async (req, res) => {
    const tenant = mapTenant(req.tenant);
    res.json({
      tenant: {
        id: tenant.id,
        name: tenant.name,
        slug: tenant.slug,
        status: tenant.status,
        contactEmail: tenant.contactEmail,
        contactPhone: tenant.contactPhone,
        city: tenant.city,
        branding: tenant.branding,
        settings: tenant.settings,
        commissionRate: tenant.commissionRate,
        createdAt: tenant.createdAt,
      },
      role: req.tenantRole,
      permissions: permissionsFor(req.tenantRole ?? ''),
      entitlements: req.entitlements,
    });
  }),
);

tenantRouter.patch(
  '/:tenantId',
  requirePermission('tenant:update'),
  asyncHandler(async (req, res) => {
    const body = tenantUpdateSchema.parse(req.body);
    const updated = await scopeOf(req).update(body as Record<string, unknown>);
    res.json({ tenant: mapTenant(updated) });
  }),
);

tenantRouter.patch(
  '/:tenantId/settings',
  requirePermission('tenant:update'),
  asyncHandler(async (req, res) => {
    const body = tenantSettingsSchema.parse(req.body);
    if (body.branding && !hasFeature(req.entitlements!, 'custom_branding')) {
      throw new PlanLimitError('Custom branding is not included in your current plan', {
        feature: 'custom_branding',
        plan: req.entitlements!.planCode,
      });
    }
    const scope = scopeOf(req);
    const current = await scope.get();
    const data: Record<string, unknown> = {};
    if (body.branding) {
      data.branding = toJson({ ...parseJsonObject(current.branding, {}), ...body.branding });
    }
    if (body.settings) {
      data.settings = toJson({ ...parseJsonObject(current.settings, {}), ...body.settings });
    }
    const updated = await scope.update(data);
    res.json({ tenant: mapTenant(updated) });
  }),
);

tenantRouter.get(
  '/:tenantId/entitlements',
  asyncHandler(async (req, res) => {
    res.json({ entitlements: req.entitlements });
  }),
);

tenantRouter.get(
  '/:tenantId/audit',
  requirePermission('tenant:read'),
  asyncHandler(async (req, res) => {
    res.json({ events: await listAuditLog(req.tenant!.id, 100) });
  }),
);

/* -------------------------------------------------------------------- halls */

tenantRouter.get(
  '/:tenantId/halls',
  requirePermission('hall:read'),
  asyncHandler(async (req, res) => {
    const status = typeof req.query.status === 'string' ? req.query.status : undefined;
    const halls = await scopeOf(req).hall.findMany({
      where: status ? { status } : {},
      orderBy: { createdAt: 'desc' },
    });
    res.json({ halls: halls.map(mapHall) });
  }),
);

tenantRouter.post(
  '/:tenantId/halls',
  requirePermission('hall:create'),
  asyncHandler(async (req, res) => {
    const body = hallCreateSchema.parse(req.body);
    const scope = scopeOf(req);
    const entitlements = req.entitlements!;

    const count = await scope.hall.count();
    if (entitlements.maxHalls > 0 && count >= entitlements.maxHalls) {
      throw new PlanLimitError(`Your ${entitlements.planName} plan allows ${entitlements.maxHalls} hall(s)`, {
        limit: 'maxHalls',
        maxHalls: entitlements.maxHalls,
        current: count,
        plan: entitlements.planCode,
      });
    }
    if (count >= 1 && !hasFeature(entitlements, 'multi_hall')) {
      throw new PlanLimitError('Multiple halls require a plan with multi_hall', {
        feature: 'multi_hall',
        plan: entitlements.planCode,
      });
    }

    const slug = body.slug ?? slugify(body.name);
    if (await scope.hall.findFirst({ where: { slug } })) {
      throw new ConflictError('A hall with that slug already exists', 'SLUG_TAKEN');
    }

    const hall = await scope.hall.create({
      data: {
        name: body.name,
        slug,
        description: body.description ?? '',
        city: body.city,
        address: body.address ?? '',
        capacity: body.capacity,
        basePriceCents: body.basePriceCents,
        status: body.status ?? 'draft',
        amenities: toJson(body.amenities ?? []),
      },
    });
    await scope.auditLog.create({
      data: { actorUserId: req.auth!.userId, action: 'hall.created', entity: 'hall', entityId: hall.id },
    });
    res.status(201).json({ hall: mapHall(hall) });
  }),
);

tenantRouter.get(
  '/:tenantId/halls/:hallId',
  requirePermission('hall:read'),
  asyncHandler(async (req, res) => {
    const hall = await scopeOf(req).hall.findFirstOrThrow({ where: { id: req.params.hallId } });
    res.json({ hall: mapHall(hall) });
  }),
);

tenantRouter.patch(
  '/:tenantId/halls/:hallId',
  requirePermission('hall:update'),
  asyncHandler(async (req, res) => {
    const body = hallUpdateSchema.parse(req.body);
    const data: Record<string, unknown> = { ...body };
    if (body.amenities) data.amenities = toJson(body.amenities);
    const hall = await scopeOf(req).hall.update({ where: { id: req.params.hallId }, data });
    res.json({ hall: mapHall(hall) });
  }),
);

tenantRouter.delete(
  '/:tenantId/halls/:hallId',
  requirePermission('hall:delete'),
  asyncHandler(async (req, res) => {
    await scopeOf(req).hall.delete({ where: { id: req.params.hallId } });
    res.status(204).send();
  }),
);

tenantRouter.post(
  '/:tenantId/halls/:hallId/publish',
  requirePermission('hall:publish'),
  requireFeature('public_listing'),
  asyncHandler(async (req, res) => {
    const status = String(req.body?.status ?? 'published');
    if (!['draft', 'published', 'hidden'].includes(status)) {
      throw new ValidationError('status must be draft, published or hidden');
    }
    const hall = await scopeOf(req).hall.update({
      where: { id: req.params.hallId },
      data: { status },
    });
    res.json({ hall: mapHall(hall) });
  }),
);

/* ----------------------------------------------------------------- packages */

tenantRouter.get(
  '/:tenantId/packages',
  requirePermission('package:read'),
  asyncHandler(async (req, res) => {
    const hallId = typeof req.query.hallId === 'string' ? req.query.hallId : undefined;
    const packages = await scopeOf(req).package.findMany({
      where: hallId ? { hallId } : {},
      orderBy: { createdAt: 'desc' },
    });
    res.json({ packages: packages.map(mapPackage) });
  }),
);

tenantRouter.post(
  '/:tenantId/packages',
  requirePermission('package:write'),
  asyncHandler(async (req, res) => {
    const body = packageSchema.parse(req.body);
    const scope = scopeOf(req);
    const hall = await scope.hall.findFirst({ where: { id: body.hallId } });
    if (!hall) throw new NotFoundError('Hall not found');
    const pkg = await scope.package.create({
      data: {
        hallId: hall.id,
        name: body.name,
        description: body.description ?? '',
        priceCents: body.priceCents,
        guestCapacity: body.guestCapacity ?? null,
        inclusions: toJson(body.inclusions ?? []),
        active: body.active ?? true,
      },
    });
    res.status(201).json({ package: mapPackage(pkg) });
  }),
);

tenantRouter.get(
  '/:tenantId/packages/:packageId',
  requirePermission('package:read'),
  asyncHandler(async (req, res) => {
    const pkg = await scopeOf(req).package.findFirstOrThrow({ where: { id: req.params.packageId } });
    res.json({ package: mapPackage(pkg) });
  }),
);

tenantRouter.patch(
  '/:tenantId/packages/:packageId',
  requirePermission('package:write'),
  asyncHandler(async (req, res) => {
    const body = packageUpdateSchema.parse(req.body);
    const data: Record<string, unknown> = { ...body };
    if (body.inclusions) data.inclusions = toJson(body.inclusions);
    const pkg = await scopeOf(req).package.update({ where: { id: req.params.packageId }, data });
    res.json({ package: mapPackage(pkg) });
  }),
);

tenantRouter.delete(
  '/:tenantId/packages/:packageId',
  requirePermission('package:write'),
  asyncHandler(async (req, res) => {
    await scopeOf(req).package.delete({ where: { id: req.params.packageId } });
    res.status(204).send();
  }),
);

/* ----------------------------------------------------------------- services */

tenantRouter.get(
  '/:tenantId/services',
  requirePermission('service:read'),
  asyncHandler(async (req, res) => {
    const hallId = typeof req.query.hallId === 'string' ? req.query.hallId : undefined;
    const services = await scopeOf(req).service.findMany({
      where: hallId ? { hallId } : {},
      orderBy: { createdAt: 'desc' },
    });
    res.json({ services });
  }),
);

tenantRouter.post(
  '/:tenantId/services',
  requirePermission('service:write'),
  asyncHandler(async (req, res) => {
    const body = serviceSchema.parse(req.body);
    const scope = scopeOf(req);
    if (body.hallId) {
      const hall = await scope.hall.findFirst({ where: { id: body.hallId } });
      if (!hall) throw new NotFoundError('Hall not found');
    }
    const service = await scope.service.create({
      data: {
        hallId: body.hallId ?? null,
        name: body.name,
        description: body.description ?? '',
        priceCents: body.priceCents,
        unit: body.unit ?? 'per_event',
        active: body.active ?? true,
      },
    });
    res.status(201).json({ service });
  }),
);

tenantRouter.get(
  '/:tenantId/services/:serviceId',
  requirePermission('service:read'),
  asyncHandler(async (req, res) => {
    const service = await scopeOf(req).service.findFirstOrThrow({ where: { id: req.params.serviceId } });
    res.json({ service });
  }),
);

tenantRouter.patch(
  '/:tenantId/services/:serviceId',
  requirePermission('service:write'),
  asyncHandler(async (req, res) => {
    const body = serviceUpdateSchema.parse(req.body);
    const service = await scopeOf(req).service.update({ where: { id: req.params.serviceId }, data: body });
    res.json({ service });
  }),
);

tenantRouter.delete(
  '/:tenantId/services/:serviceId',
  requirePermission('service:write'),
  asyncHandler(async (req, res) => {
    await scopeOf(req).service.delete({ where: { id: req.params.serviceId } });
    res.status(204).send();
  }),
);

/* ------------------------------------------------------------------- offers */

tenantRouter.get(
  '/:tenantId/offers',
  requirePermission('offer:read'),
  asyncHandler(async (req, res) => {
    const offers = await scopeOf(req).offer.findMany({ orderBy: { createdAt: 'desc' } });
    res.json({ offers });
  }),
);

tenantRouter.post(
  '/:tenantId/offers',
  requirePermission('offer:write'),
  requireFeature('offers'),
  asyncHandler(async (req, res) => {
    const body = offerSchema.parse(req.body);
    const scope = scopeOf(req);
    if (body.hallId) {
      const hall = await scope.hall.findFirst({ where: { id: body.hallId } });
      if (!hall) throw new NotFoundError('Hall not found');
    }
    if (body.endsAt.getTime() <= body.startsAt.getTime()) {
      throw new ValidationError('endsAt must be after startsAt');
    }
    const offer = await scope.offer.create({
      data: {
        hallId: body.hallId ?? null,
        title: body.title,
        description: body.description ?? '',
        discountPercent: body.discountPercent,
        startsAt: body.startsAt,
        endsAt: body.endsAt,
        active: body.active ?? true,
      },
    });
    res.status(201).json({ offer });
  }),
);

tenantRouter.get(
  '/:tenantId/offers/:offerId',
  requirePermission('offer:read'),
  asyncHandler(async (req, res) => {
    const offer = await scopeOf(req).offer.findFirstOrThrow({ where: { id: req.params.offerId } });
    res.json({ offer });
  }),
);

tenantRouter.patch(
  '/:tenantId/offers/:offerId',
  requirePermission('offer:write'),
  requireFeature('offers'),
  asyncHandler(async (req, res) => {
    const body = offerUpdateSchema.parse(req.body);
    const offer = await scopeOf(req).offer.update({ where: { id: req.params.offerId }, data: body });
    res.json({ offer });
  }),
);

tenantRouter.delete(
  '/:tenantId/offers/:offerId',
  requirePermission('offer:write'),
  requireFeature('offers'),
  asyncHandler(async (req, res) => {
    await scopeOf(req).offer.delete({ where: { id: req.params.offerId } });
    res.status(204).send();
  }),
);

/* ----------------------------------------------------------------- bookings */

tenantRouter.get(
  '/:tenantId/bookings',
  requirePermission('booking:read'),
  asyncHandler(async (req, res) => {
    const status = typeof req.query.status === 'string' ? req.query.status : undefined;
    const bookings = await scopeOf(req).booking.findMany({
      where: status ? { status } : {},
      include: { hall: { select: { id: true, name: true } }, customer: true, package: true },
      orderBy: { createdAt: 'desc' },
    });
    res.json({ bookings });
  }),
);

tenantRouter.post(
  '/:tenantId/bookings',
  requirePermission('booking:create'),
  asyncHandler(async (req, res) => {
    const body = bookingCreateSchema.parse(req.body);
    const { booking, quote } = await createStaffBooking({
      tenantId: req.tenant!.id,
      hallId: body.hallId,
      packageId: body.packageId ?? null,
      eventDate: body.eventDate,
      guestCount: body.guestCount,
      notes: body.notes,
      actorUserId: req.auth!.userId,
      customer: {
        name: body.customerName ?? 'Walk-in customer',
        email: body.customerEmail ?? `walkin+${Date.now()}@example.com`,
        phone: body.customerPhone ?? null,
      },
    });
    res.status(201).json({ booking, quote });
  }),
);

tenantRouter.get(
  '/:tenantId/bookings/:bookingId',
  requirePermission('booking:read'),
  asyncHandler(async (req, res) => {
    const booking = await scopeOf(req).booking.findFirstOrThrow({
      where: { id: req.params.bookingId },
      include: { hall: true, customer: true, package: true },
    });
    res.json({ booking });
  }),
);

tenantRouter.patch(
  '/:tenantId/bookings/:bookingId/status',
  requirePermission('booking:update'),
  asyncHandler(async (req, res) => {
    const body = bookingStatusSchema.parse(req.body);
    if (body.status === 'cancelled') ensurePermission(req, 'booking:cancel');

    const scope = scopeOf(req);
    const existing = await scope.booking.findFirstOrThrow({ where: { id: req.params.bookingId } });
    assertTransition(existing.status, body.status);

    const booking = await scope.booking.update({
      where: { id: existing.id },
      data: { status: body.status },
    });
    await scope.auditLog.create({
      data: {
        actorUserId: req.auth!.userId,
        action: 'booking.status_changed',
        entity: 'booking',
        entityId: booking.id,
        meta: JSON.stringify({ from: existing.status, to: body.status }),
      },
    });
    res.json({ booking });
  }),
);

/* ---------------------------------------------------------------- customers */

tenantRouter.get(
  '/:tenantId/customers',
  requirePermission('customer:read'),
  asyncHandler(async (req, res) => {
    const customers = await scopeOf(req).customer.findMany({ orderBy: { createdAt: 'desc' } });
    res.json({ customers });
  }),
);

tenantRouter.post(
  '/:tenantId/customers',
  requirePermission('customer:write'),
  asyncHandler(async (req, res) => {
    const body = customerSchema.parse(req.body);
    const scope = scopeOf(req);
    const email = body.email.toLowerCase();
    if (await scope.customer.findFirst({ where: { email } })) {
      throw new ConflictError('A customer with that email already exists in this business', 'CUSTOMER_EXISTS');
    }
    const customer = await scope.customer.create({
      data: {
        email,
        name: body.name,
        phone: body.phone ?? null,
        notes: body.notes ?? '',
      },
    });
    res.status(201).json({ customer });
  }),
);

tenantRouter.patch(
  '/:tenantId/customers/:customerId',
  requirePermission('customer:write'),
  asyncHandler(async (req, res) => {
    const body = customerUpdateSchema.parse(req.body);
    const customer = await scopeOf(req).customer.update({
      where: { id: req.params.customerId },
      data: body,
    });
    res.json({ customer });
  }),
);

/* ---------------------------------------------------------------- employees */

tenantRouter.get(
  '/:tenantId/members',
  requirePermission('tenant:read'),
  asyncHandler(async (req, res) => {
    const [members, invites] = await Promise.all([
      scopeOf(req).membership.findMany({
        include: { user: { select: { id: true, name: true, email: true } } },
        orderBy: { createdAt: 'asc' },
      }),
      scopeOf(req).invite.findMany({ where: { status: 'pending' }, orderBy: { createdAt: 'desc' } }),
    ]);
    res.json({
      members: members.map((m) => ({
        id: m.id,
        userId: m.userId,
        name: m.user.name,
        email: m.user.email,
        role: m.role,
        status: m.status,
        createdAt: m.createdAt,
      })),
      pendingInvites: invites.map((i) => ({
        id: i.id,
        email: i.email,
        role: i.role,
        expiresAt: i.expiresAt,
      })),
    });
  }),
);

tenantRouter.post(
  '/:tenantId/members/invite',
  requirePermission('tenant:manage_members'),
  requireFeature('staff_accounts'),
  asyncHandler(async (req, res) => {
    const body = inviteSchema.parse(req.body);
    const entitlements = req.entitlements!;
    const activeMembers = await scopeOf(req).membership.count({ where: { status: { in: ['active', 'invited'] } } });
    if (entitlements.maxEmployees > 0 && activeMembers >= entitlements.maxEmployees + 1) {
      throw new PlanLimitError(`Your ${entitlements.planName} plan allows ${entitlements.maxEmployees} employee(s)`, {
        limit: 'maxEmployees',
        maxEmployees: entitlements.maxEmployees,
        current: activeMembers - 1,
        plan: entitlements.planCode,
      });
    }
    const invite = await inviteEmployee({
      tenantId: req.tenant!.id,
      email: body.email,
      role: body.role,
      invitedByUserId: req.auth!.userId,
    });
    res.status(201).json({
      invite: { id: invite.id, email: invite.email, role: invite.role, token: invite.token, expiresAt: invite.expiresAt },
      acceptUrl: `/invite/${invite.token}`,
    });
  }),
);

tenantRouter.patch(
  '/:tenantId/members/:memberId',
  requirePermission('tenant:manage_members'),
  asyncHandler(async (req, res) => {
    const body = memberUpdateSchema.parse(req.body);
    const scope = scopeOf(req);
    const member = await scope.membership.findFirstOrThrow({ where: { id: req.params.memberId } });
    if (member.role === 'tenant_owner') {
      throw new ForbiddenError('The owner role cannot be changed', 'OWNER_IMMUTABLE');
    }
    const updated = await scope.membership.update({
      where: { id: member.id },
      data: { role: body.role, ...(body.status ? { status: body.status } : {}) },
    });
    res.json({ member: updated });
  }),
);

tenantRouter.delete(
  '/:tenantId/members/:memberId',
  requirePermission('tenant:manage_members'),
  asyncHandler(async (req, res) => {
    const scope = scopeOf(req);
    const member = await scope.membership.findFirstOrThrow({ where: { id: req.params.memberId } });
    if (member.role === 'tenant_owner') {
      throw new ForbiddenError('The owner cannot be removed', 'OWNER_IMMUTABLE');
    }
    await scope.membership.delete({ where: { id: member.id } });
    res.status(204).send();
  }),
);

/* ---------------------------------------------------------------- analytics */

tenantRouter.get(
  '/:tenantId/analytics',
  requirePermission('analytics:read'),
  requireFeature('analytics'),
  asyncHandler(async (req, res) => {
    const scope = scopeOf(req);
    const [halls, bookings, customers, gmv] = await Promise.all([
      scope.hall.count(),
      scope.booking.count(),
      scope.customer.count(),
      scope.booking.aggregate({
        _sum: { totalCents: true },
        where: { status: { in: ['confirmed', 'completed'] } },
      }),
    ]);
    const byStatus = await scope.booking.groupBy({ by: ['status'], _count: { _all: true } });
    const topHalls = await scope.booking.groupBy({
      by: ['hallId'],
      _count: { _all: true },
      _sum: { totalCents: true },
      orderBy: { _count: { hallId: 'desc' } },
      take: 5,
    });
    res.json({
      halls,
      bookings,
      customers,
      gmvCents: gmv._sum.totalCents ?? 0,
      commissionRate: req.tenant!.commissionRate,
      commissionCents: Math.round((gmv._sum.totalCents ?? 0) * req.tenant!.commissionRate),
      bookingsByStatus: byStatus.map((row) => ({ status: row.status, count: row._count._all })),
      topHalls,
    });
  }),
);
