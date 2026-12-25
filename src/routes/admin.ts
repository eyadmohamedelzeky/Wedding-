import { Router } from 'express';
import {
  adminAnalytics,
  adminListBookings,
  adminListHalls,
  adminRecentBookings,
  adminTenantDetail,
  createPlan,
  listPlans,
  listTenantsWithBilling,
  setTenantStatus,
  updatePlan,
  updateTenantCommission,
} from '../db/platform';
import { asyncHandler } from '../lib/async';
import { entitlementsFor } from '../lib/entitlements';
import { NotFoundError, ValidationError } from '../lib/errors';
import { requirePlatformAdmin } from '../middleware/auth';
import {
  adminCommissionSchema,
  adminPlanSchema,
  adminPlanUpdateSchema,
  adminSubscriptionSchema,
  adminTenantActionSchema,
} from '../http/schemas';
import { setTenantPlan } from '../services/subscription';

export const adminRouter = Router();

adminRouter.use(requirePlatformAdmin);

function tenantSummary(tenant: any) {
  const ent = entitlementsFor(tenant);
  return {
    id: tenant.id,
    name: tenant.name,
    slug: tenant.slug,
    status: tenant.status,
    city: tenant.city,
    contactEmail: tenant.contactEmail,
    commissionRate: tenant.commissionRate,
    createdAt: tenant.createdAt,
    plan: ent.planCode,
    subscriptionStatus: ent.subscriptionStatus,
    isLive: ent.isLive,
    currentPeriodEnd: ent.currentPeriodEnd,
    counts: tenant._count,
  };
}

adminRouter.get(
  '/tenants',
  asyncHandler(async (req, res) => {
    const status = typeof req.query.status === 'string' ? req.query.status : undefined;
    const tenants = await listTenantsWithBilling();
    res.json({
      tenants: tenants.filter((t) => !status || t.status === status).map(tenantSummary),
    });
  }),
);

adminRouter.get(
  '/tenants/:tenantId',
  asyncHandler(async (req, res) => {
    const tenant = await adminTenantDetail(req.params.tenantId);
    if (!tenant) throw new NotFoundError('Tenant not found');
    res.json({
      tenant: {
        ...tenantSummary({ ...tenant, _count: tenant._count }),
        branding: JSON.parse(tenant.branding || '{}'),
        settings: JSON.parse(tenant.settings || '{}'),
        subscriptions: tenant.subscriptions.map((s) => ({
          id: s.id,
          plan: s.plan.code,
          period: s.period,
          status: s.status,
          currentPeriodEnd: s.currentPeriodEnd,
        })),
        members: tenant.memberships.map((m) => ({
          id: m.id,
          name: m.user.name,
          email: m.user.email,
          role: m.role,
          status: m.status,
        })),
        halls: tenant.halls.map((h) => ({
          id: h.id,
          name: h.name,
          city: h.city,
          capacity: h.capacity,
          status: h.status,
          basePriceCents: h.basePriceCents,
        })),
      },
      recentBookings: await adminRecentBookings(tenant.id, 20),
    });
  }),
);

const ACTIONS: Record<string, string> = {
  approve: 'approved',
  reject: 'rejected',
  suspend: 'suspended',
  activate: 'approved',
};

adminRouter.patch(
  '/tenants/:tenantId/commission',
  asyncHandler(async (req, res) => {
    const body = adminCommissionSchema.parse(req.body);
    const existing = await adminTenantDetail(req.params.tenantId);
    if (!existing) throw new NotFoundError('Tenant not found');
    const tenant = await updateTenantCommission(req.params.tenantId, body.commissionRate, req.auth!.userId);
    res.json({ tenant: { id: tenant.id, commissionRate: tenant.commissionRate } });
  }),
);

adminRouter.post(
  '/tenants/:tenantId/subscription',
  asyncHandler(async (req, res) => {
    const body = adminSubscriptionSchema.parse(req.body);
    const subscription = await setTenantPlan({
      tenantId: req.params.tenantId,
      planCode: body.planCode,
      period: body.period,
      status: body.status,
    });
    res.json({ subscription });
  }),
);

adminRouter.get(
  '/halls',
  asyncHandler(async (_req, res) => {
    const halls = await adminListHalls();
    res.json({
      halls: halls.map((h) => ({
        id: h.id,
        name: h.name,
        city: h.city,
        capacity: h.capacity,
        status: h.status,
        basePriceCents: h.basePriceCents,
        tenant: h.tenant,
      })),
    });
  }),
);

adminRouter.get(
  '/bookings',
  asyncHandler(async (_req, res) => {
    const bookings = await adminListBookings();
    res.json({ bookings });
  }),
);

adminRouter.get(
  '/plans',
  asyncHandler(async (_req, res) => {
    const plans = await listPlans();
    res.json({ plans: plans.map((p) => ({ ...p, features: JSON.parse(p.features) })) });
  }),
);

adminRouter.post(
  '/plans',
  asyncHandler(async (req, res) => {
    const body = adminPlanSchema.parse(req.body);
    const plan = await createPlan(body);
    res.status(201).json({ plan: { ...plan, features: JSON.parse(plan.features) } });
  }),
);

adminRouter.patch(
  '/plans/:planId',
  asyncHandler(async (req, res) => {
    const body = adminPlanUpdateSchema.parse(req.body);
    const plan = await updatePlan(req.params.planId, body as Record<string, unknown>);
    res.json({ plan: { ...plan, features: JSON.parse(plan.features) } });
  }),
);

adminRouter.get(
  '/analytics',
  asyncHandler(async (_req, res) => {
    res.json(await adminAnalytics());
  }),
);

/* Keep the generic :action route last so specific sub-paths are not swallowed. */
adminRouter.post(
  '/tenants/:tenantId/:action',
  asyncHandler(async (req, res) => {
    const action = String(req.params.action);
    const status = ACTIONS[action];
    if (!status) throw new ValidationError(`Unknown action "${action}"`);
    adminTenantActionSchema.parse(req.body ?? {});
    const existing = await adminTenantDetail(req.params.tenantId);
    if (!existing) throw new NotFoundError('Tenant not found');
    const tenant = await setTenantStatus(req.params.tenantId, status, req.auth!.userId);
    res.json({ tenant: { id: tenant.id, status: tenant.status } });
  }),
);
