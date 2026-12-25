import { prisma } from './client';
import { entitlementsFor, hasFeature, type TenantWithBilling } from '../lib/entitlements';
import { parseJsonArray, parseJsonObject } from '../lib/json';

/**
 * Platform-level (deliberately NOT tenant-scoped) data access.
 *
 * Only four callers may use this module: authentication (global user table),
 * tenant onboarding (a tenant does not exist yet), public browsing (approved
 * tenants' public catalogue), and the super-admin API. Tenant-scoped reads and
 * writes belong in db/scope.ts and nowhere else.
 */

/* ------------------------------------------------------------------ users */

export function findUserByEmail(email: string) {
  return prisma.user.findUnique({ where: { email: email.toLowerCase() } });
}

export function findUserById(id: string) {
  return prisma.user.findUnique({ where: { id } });
}

export function createUser(data: {
  email: string;
  passwordHash: string;
  name: string;
  phone?: string | null;
  isPlatformAdmin?: boolean;
}) {
  return prisma.user.create({
    data: { ...data, email: data.email.toLowerCase() },
  });
}

export function countUsers() {
  return prisma.user.count();
}

/* ----------------------------------------------------------------- tenants */

export function findTenantWithBilling(tenantId: string): Promise<TenantWithBilling | null> {
  return prisma.tenant.findUnique({
    where: { id: tenantId },
    include: { subscriptions: { include: { plan: true } } },
  }) as Promise<TenantWithBilling | null>;
}

export function findTenantBySlug(slug: string): Promise<TenantWithBilling | null> {
  return prisma.tenant.findUnique({
    where: { slug },
    include: { subscriptions: { include: { plan: true } } },
  }) as Promise<TenantWithBilling | null>;
}

export async function listTenantsWithBilling(): Promise<
  (TenantWithBilling & { _count: { halls: number; memberships: number; bookings: number } })[]
> {
  return prisma.tenant.findMany({
    include: {
      subscriptions: { include: { plan: true } },
      _count: { select: { halls: true, memberships: true, bookings: true } },
    },
    orderBy: { createdAt: 'desc' },
  }) as any;
}

export function membershipsForUser(userId: string) {
  return prisma.membership.findMany({
    where: { userId },
    include: { tenant: { include: { subscriptions: { include: { plan: true } } } } },
    orderBy: { createdAt: 'asc' },
  });
}

/* ------------------------------------------------------------- public API */

export type PublicHall = {
  id: string;
  name: string;
  nameAr: string | null;
  city: string;
  cityAr: string | null;
  capacity: number;
  basePriceCents: number;
  description: string;
  descriptionAr: string | null;
  amenities: string[];
  amenitiesAr: string[];
  tenant: { id: string; name: string; nameAr: string | null; slug: string; branding: Record<string, unknown> };
  packages: {
    id: string;
    name: string;
    nameAr: string | null;
    priceCents: number;
    guestCapacity: number | null;
    inclusions: string[];
    inclusionsAr: string[];
  }[];
  services: { id: string; name: string; nameAr: string | null; priceCents: number; unit: string }[];
  offers: { id: string; title: string; titleAr: string | null; discountPercent: number; endsAt: Date }[];
};

export type PublicHallFilter = {
  city?: string;
  minCapacity?: number;
  date?: Date;
  q?: string;
  page?: number;
  pageSize?: number;
};

function toPublicHall(hall: any): PublicHall {
  return {
    id: hall.id,
    name: hall.name,
    nameAr: hall.nameAr ?? null,
    city: hall.city,
    cityAr: hall.cityAr ?? null,
    capacity: hall.capacity,
    basePriceCents: hall.basePriceCents,
    description: hall.description,
    descriptionAr: hall.descriptionAr ?? null,
    amenities: parseJsonArray(hall.amenities),
    amenitiesAr: parseJsonArray(hall.amenitiesAr),
    tenant: {
      id: hall.tenant.id,
      name: hall.tenant.name,
      nameAr: hall.tenant.nameAr ?? null,
      slug: hall.tenant.slug,
      branding: parseJsonObject(hall.tenant.branding, {}),
    },
    packages: (hall.packages ?? []).map((p: any) => ({
      id: p.id,
      name: p.name,
      nameAr: p.nameAr ?? null,
      priceCents: p.priceCents,
      guestCapacity: p.guestCapacity ?? null,
      inclusions: parseJsonArray(p.inclusions),
      inclusionsAr: parseJsonArray(p.inclusionsAr),
    })),
    services: (hall.services ?? []).map((s: any) => ({
      id: s.id,
      name: s.name,
      nameAr: s.nameAr ?? null,
      priceCents: s.priceCents,
      unit: s.unit,
    })),
    offers: (hall.offers ?? []).map((o: any) => ({
      id: o.id,
      title: o.title,
      titleAr: o.titleAr ?? null,
      discountPercent: o.discountPercent,
      endsAt: o.endsAt,
    })),
  };
}

const PUBLIC_HALL_INCLUDE = {
  tenant: { include: { subscriptions: { include: { plan: true } } } },
  packages: { where: { active: true } },
  services: { where: { active: true } },
  offers: { where: { active: true } },
} as const;

function publicEligible(hall: any, now: Date): boolean {
  const ent = entitlementsFor(hall.tenant as TenantWithBilling, now);
  return ent.isPubliclyLive && hasFeature(ent, 'public_listing');
}

/**
 * Public catalogue: halls of approved tenants whose subscription is live and whose
 * plan includes public_listing. Pending, rejected, suspended and expired tenants
 * never appear here.
 */
export async function searchPublicHalls(
  filter: PublicHallFilter,
): Promise<{ items: PublicHall[]; total: number; page: number; pageSize: number }> {
  const page = Math.max(1, filter.page ?? 1);
  const pageSize = Math.min(50, Math.max(1, filter.pageSize ?? 12));
  const now = new Date();

  const halls = await prisma.hall.findMany({
    where: {
      status: 'published',
      ...(filter.city ? { city: { contains: filter.city } } : {}),
      ...(filter.minCapacity ? { capacity: { gte: filter.minCapacity } } : {}),
      ...(filter.q
        ? {
            OR: [
              { name: { contains: filter.q } },
              { description: { contains: filter.q } },
              { city: { contains: filter.q } },
            ],
          }
        : {}),
      tenant: { status: 'approved' },
    },
    include: PUBLIC_HALL_INCLUDE,
    orderBy: [{ capacity: 'asc' }, { name: 'asc' }],
  });

  let eligible = halls.filter((hall) => publicEligible(hall, now));

  if (filter.date) {
    const dayStart = new Date(filter.date);
    dayStart.setHours(0, 0, 0, 0);
    const dayEnd = new Date(dayStart);
    dayEnd.setDate(dayEnd.getDate() + 1);
    const taken = await prisma.booking.findMany({
      where: {
        hallId: { in: eligible.map((h) => h.id) },
        eventDate: { gte: dayStart, lt: dayEnd },
        status: { in: ['pending', 'confirmed'] },
      },
      select: { hallId: true },
    });
    const takenIds = new Set(taken.map((t) => t.hallId));
    eligible = eligible.filter((hall) => !takenIds.has(hall.id));
  }

  const total = eligible.length;
  const slice = eligible.slice((page - 1) * pageSize, page * pageSize);
  return { items: slice.map(toPublicHall), total, page, pageSize };
}

/** Hero numbers for the landing page: live halls, live businesses, cities. */
export async function publicStats(): Promise<{ halls: number; tenants: number; cities: number }> {
  const halls = await prisma.hall.findMany({
    where: { status: 'published', tenant: { status: 'approved' } },
    include: PUBLIC_HALL_INCLUDE,
  });
  const now = new Date();
  const live = halls.filter((hall) => publicEligible(hall, now));
  return {
    halls: live.length,
    tenants: new Set(live.map((hall) => hall.tenantId)).size,
    cities: new Set(live.map((hall) => hall.city.trim().toLowerCase())).size,
  };
}

export async function getPublicHall(hallId: string): Promise<PublicHall | null> {
  const hall = await prisma.hall.findFirst({
    where: { id: hallId, status: 'published', tenant: { status: 'approved' } },
    include: PUBLIC_HALL_INCLUDE,
  });
  if (!hall || !publicEligible(hall, new Date())) return null;
  return toPublicHall(hall);
}

/* -------------------------------------------------------------- super admin */

export function adminListHalls(take = 200) {
  return prisma.hall.findMany({
    include: { tenant: { select: { id: true, name: true, status: true } } },
    orderBy: { createdAt: 'desc' },
    take,
  });
}

export function adminListBookings(take = 200) {
  return prisma.booking.findMany({
    include: {
      tenant: { select: { id: true, name: true } },
      hall: { select: { id: true, name: true, city: true } },
    },
    orderBy: { createdAt: 'desc' },
    take,
  });
}

export async function adminAnalytics() {
  const [tenants, halls, bookings, plans] = await Promise.all([
    listTenantsWithBilling(),
    prisma.hall.count(),
    prisma.booking.findMany({
      select: { status: true, totalCents: true, tenantId: true, createdAt: true },
    }),
    prisma.plan.findMany({ orderBy: { sortOrder: 'asc' } }),
  ]);

  const byStatus = { pending: 0, approved: 0, suspended: 0, rejected: 0 } as Record<string, number>;
  for (const tenant of tenants) byStatus[tenant.status] = (byStatus[tenant.status] ?? 0) + 1;

  const gmvCents = bookings
    .filter((b) => ['confirmed', 'completed'].includes(b.status))
    .reduce((sum, b) => sum + b.totalCents, 0);

  const commissionCents = tenants.reduce((sum, tenant) => {
    const confirmed = bookings.filter(
      (b) => b.tenantId === tenant.id && ['confirmed', 'completed'].includes(b.status),
    );
    const tenantGmv = confirmed.reduce((s, b) => s + b.totalCents, 0);
    return sum + Math.round(tenantGmv * tenant.commissionRate);
  }, 0);

  const planRows = plans.map((plan) => {
    const subs = tenants
      .flatMap((t) => t.subscriptions)
      .filter((s) => s.planId === plan.id && s.status !== 'expired' && s.status !== 'canceled');
    const mrrCents = subs.reduce(
      (sum, s) => sum + (s.period === 'annual' ? Math.round(plan.annualPriceCents / 12) : plan.monthlyPriceCents),
      0,
    );
    return {
      code: plan.code,
      name: plan.name,
      nameAr: plan.nameAr ?? null,
      subscribers: subs.length,
      mrrCents,
    };
  });

  return {
    tenants: { total: tenants.length, byStatus },
    halls: { total: halls },
    bookings: {
      total: bookings.length,
      pending: bookings.filter((b) => b.status === 'pending').length,
      confirmed: bookings.filter((b) => b.status === 'confirmed').length,
      cancelled: bookings.filter((b) => b.status === 'cancelled').length,
      gmvCents,
      commissionCents,
    },
    plans: planRows,
  };
}

export function listPlans() {
  return prisma.plan.findMany({ orderBy: { sortOrder: 'asc' } });
}

/**
 * Membership lookup is the authorization bootstrap: tenant context does not exist
 * until we know the caller belongs to the tenant, so this read cannot be scoped.
 * It returns the caller's own membership row only.
 */
export function findMembership(tenantId: string, userId: string) {
  return prisma.membership.findUnique({
    where: { tenantId_userId: { tenantId, userId } },
  });
}

export function findPlanByCode(code: string) {
  return prisma.plan.findUnique({ where: { code } });
}

export function findPlanById(id: string) {
  return prisma.plan.findUnique({ where: { id } });
}

export function listAuditLog(tenantId: string | null, take = 100) {
  return prisma.auditLog.findMany({
    where: tenantId ? { tenantId } : {},
    orderBy: { createdAt: 'desc' },
    take,
  });
}

/* ------------------------------------------------------- super-admin writes */

export async function setTenantStatus(tenantId: string, status: string, actorUserId?: string) {
  const tenant = await prisma.tenant.update({
    where: { id: tenantId },
    data: { status, ...(status === 'approved' ? { approvedAt: new Date() } : {}) },
  });
  await prisma.auditLog.create({
    data: {
      tenantId: tenant.id,
      actorUserId: actorUserId ?? null,
      action: `tenant.${status}`,
      entity: 'tenant',
      entityId: tenant.id,
    },
  });
  return tenant;
}

export async function updateTenantCommission(tenantId: string, commissionRate: number, actorUserId?: string) {
  const tenant = await prisma.tenant.update({ where: { id: tenantId }, data: { commissionRate } });
  await prisma.auditLog.create({
    data: {
      tenantId: tenant.id,
      actorUserId: actorUserId ?? null,
      action: 'tenant.commission_updated',
      entity: 'tenant',
      entityId: tenant.id,
      meta: JSON.stringify({ commissionRate }),
    },
  });
  return tenant;
}

export function createPlan(data: {
  code: string;
  name: string;
  monthlyPriceCents: number;
  annualPriceCents: number;
  trialDays?: number;
  features: string[];
  maxHalls: number;
  maxEmployees: number;
  isPublic?: boolean;
  sortOrder?: number;
}) {
  return prisma.plan.create({
    data: { ...data, features: JSON.stringify(data.features) },
  });
}

export function updatePlan(id: string, data: Record<string, unknown>) {
  const payload: Record<string, unknown> = { ...data };
  if (Array.isArray(payload.features)) payload.features = JSON.stringify(payload.features);
  return prisma.plan.update({ where: { id }, data: payload });
}

export function adminTenantDetail(tenantId: string) {
  return prisma.tenant.findUnique({
    where: { id: tenantId },
    include: {
      subscriptions: { include: { plan: true } },
      memberships: { include: { user: { select: { id: true, name: true, email: true } } } },
      halls: { orderBy: { createdAt: 'desc' } },
      _count: { select: { halls: true, bookings: true, customers: true, memberships: true } },
    },
  });
}

export function adminRecentBookings(tenantId: string, take = 20) {
  return prisma.booking.findMany({
    where: { tenantId },
    include: { hall: { select: { name: true } }, customer: { select: { name: true, email: true } } },
    orderBy: { createdAt: 'desc' },
    take,
  });
}

/** A customer's own bookings, across every tenant they have booked with. */
export function bookingsForUser(userId: string) {
  return prisma.booking.findMany({
    where: { userId },
    include: {
      tenant: { select: { id: true, name: true, slug: true } },
      hall: { select: { id: true, name: true, city: true } },
      package: { select: { name: true } },
    },
    orderBy: { eventDate: 'desc' },
  });
}

export function findTenantForHall(hallId: string) {
  return prisma.hall.findUnique({ where: { id: hallId }, select: { tenantId: true } });
}

export function findInviteByToken(token: string) {
  return prisma.employeeInvite.findUnique({
    where: { token },
    include: { tenant: { select: { id: true, name: true } } },
  });
}
