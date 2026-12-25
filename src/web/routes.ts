import { Router } from 'express';
import type { Request, Response } from 'express';
import { config } from '../config';
import {
  adminAnalytics,
  adminListBookings,
  adminListHalls,
  adminTenantDetail,
  bookingsForUser,
  createUser,
  findInviteByToken,
  findMembership,
  findTenantWithBilling,
  findUserByEmail,
  getPublicHall,
  listPlans,
  listTenantsWithBilling,
  membershipsForUser,
  publicStats,
  searchPublicHalls,
  setTenantStatus,
  updateTenantCommission,
} from '../db/platform';
import { tenantScope } from '../db/scope';
import { asyncHandler } from '../lib/async';
import { entitlementsFor, hasFeature } from '../lib/entitlements';
import { AppError, ForbiddenError, NotFoundError, UnauthorizedError } from '../lib/errors';
import { formatCents } from '../lib/money';
import { parseJsonArray, parseJsonObject, toJson } from '../lib/json';
import { hashPassword, verifyPassword } from '../lib/password';
import { signToken } from '../lib/tokens';
import { permissionsFor, roleHasPermission, type Permission, type TenantRole } from '../rbac';
import { hasKey } from '../i18n';
import { LANG_COOKIE } from '../middleware/locale';
import { createPublicBooking } from '../services/booking';
import { acceptInvite, inviteEmployee, registerTenant } from '../services/onboarding';
import { setTenantPlan } from '../services/subscription';

export const webRouter = Router();

/* ------------------------------------------------------------------ helpers */

type PageCtx = {
  tenant: any;
  membership: any;
  role: TenantRole | null;
  entitlements: ReturnType<typeof entitlementsFor>;
  scope: ReturnType<typeof tenantScope>;
  perms: Permission[];
};

async function loadTenant(req: Request, tenantId: string): Promise<PageCtx> {
  if (!req.auth) throw new UnauthorizedError();
  const tenant = await findTenantWithBilling(tenantId);
  if (!tenant) throw new NotFoundError('Business not found');
  const membership = await findMembership(tenant.id, req.auth.userId);
  if (!membership && !req.auth.isPlatformAdmin) {
    throw new ForbiddenError('You are not a member of this business');
  }
  if (membership && membership.status !== 'active') {
    throw new ForbiddenError('Your membership in this business is not active');
  }
  const role = membership ? (membership.role as TenantRole) : null;
  return {
    tenant,
    membership,
    role,
    entitlements: entitlementsFor(tenant),
    scope: tenantScope(tenant.id),
    perms: role ? permissionsFor(role) : [],
  };
}

function can(req: Request, ctx: PageCtx, permission: Permission): boolean {
  if (req.auth?.isPlatformAdmin) return true;
  return Boolean(ctx.role && roleHasPermission(ctx.role, permission));
}

function requireCan(req: Request, ctx: PageCtx, permission: Permission): void {
  if (!can(req, ctx, permission)) {
    throw new ForbiddenError(`This action needs the "${permission}" permission`);
  }
}

function needsUser(req: Request, res: Response): boolean {
  if (req.auth) return true;
  res.redirect(`/login?next=${encodeURIComponent(req.originalUrl)}`);
  return false;
}

/**
 * Page locals. Flash messages (ok/err) are resolved by the locale middleware from
 * dictionary keys, so no user-facing English string is written in a route.
 */
function base(req: Request, extra: Record<string, unknown> = {}) {
  return {
    user: req.auth ?? null,
    currency: config.currency,
    money: (cents: number) => formatCents(cents, config.currency),
    ...extra,
  };
}

/** AppError code -> dictionary key, so the flash is translated at render time. */
function errKey(error: unknown): string {
  if (error instanceof AppError) {
    const key = `err.${error.code}`;
    if (hasKey('en', key)) return key;
  }
  return 'err.GENERIC';
}

const todayIso = () => new Date().toISOString().slice(0, 10);

/* -------------------------------------------------------------- locale + plans */

/** The switcher writes a cookie and returns to the same page. */
webRouter.get('/lang/:locale', (req, res) => {
  const target = req.params.locale === 'ar' ? 'ar' : 'en';
  res.cookie(LANG_COOKIE, target, {
    maxAge: 365 * 24 * 60 * 60 * 1000,
    sameSite: 'lax',
    httpOnly: false,
  });
  const next = typeof req.query.next === 'string' && req.query.next.startsWith('/') ? req.query.next : '/';
  res.redirect(next);
});

webRouter.get(
  '/plans',
  asyncHandler(async (req, res) => {
    const plans = await listPlans();
    res.render('plans', base(req, { plans }));
  }),
);

/* ------------------------------------------------------------------ public */

webRouter.get(
  '/',
  asyncHandler(async (req, res) => {
    const city = typeof req.query.city === 'string' ? req.query.city : undefined;
    const minCapacity = req.query.minCapacity ? Number(req.query.minCapacity) : undefined;
    const date = typeof req.query.date === 'string' && req.query.date ? new Date(req.query.date) : undefined;
    const q = typeof req.query.q === 'string' ? req.query.q : undefined;

    const page = Number(req.query.page) > 0 ? Number(req.query.page) : 1;
    const [result, plans, stats] = await Promise.all([
      searchPublicHalls({ city, minCapacity, date, q, page, pageSize: 9 }),
      listPlans(),
      publicStats(),
    ]);
    const totalPages = Math.max(1, Math.ceil(result.total / result.pageSize));
    res.render('home', base(req, {
      result,
      plans,
      stats,
      totalPages,
      page,
      filters: { city, minCapacity, date, q },
      todayIso,
    }));
  }),
);

webRouter.get(
  '/halls/:hallId',
  asyncHandler(async (req, res) => {
    const hall = await getPublicHall(req.params.hallId);
    if (!hall) throw new NotFoundError('Hall not found');
    res.render('hall', base(req, { hall, todayIso, errorKey: null }));
  }),
);

webRouter.post(
  '/halls/:hallId/book',
  asyncHandler(async (req, res) => {
    if (!req.auth) {
      res.redirect(`/login?next=${encodeURIComponent(`/halls/${req.params.hallId}`)}`);
      return;
    }
    const hall = await getPublicHall(req.params.hallId);
    if (!hall) throw new NotFoundError('Hall not found');

    try {
      const { booking } = await createPublicBooking({
        tenantId: hall.tenant.id,
        hallId: hall.id,
        packageId: req.body.packageId ? String(req.body.packageId) : null,
        eventDate: new Date(String(req.body.eventDate)),
        guestCount: Number(req.body.guestCount),
        notes: String(req.body.notes ?? ''),
        userId: req.auth.userId,
        customerName: String(req.body.customerName || req.auth.name),
        customerEmail: String(req.body.customerEmail || req.auth.email),
        customerPhone: req.body.customerPhone ? String(req.body.customerPhone) : null,
        source: 'public',
      });
      res.redirect(`/account?ok=flash.bookingSent&arg=${encodeURIComponent(booking.id.slice(-6))}`);
    } catch (error) {
      res.status(400).render('hall', base(req, { hall, todayIso, errorKey: errKey(error) }));
    }
  }),
);

webRouter.get(
  '/account',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const bookings = await bookingsForUser(req.auth!.userId);
    res.render('account', base(req, { bookings }));
  }),
);

/* -------------------------------------------------------------------- auth */

webRouter.get('/login', (req, res) => {
  res.render('login', base(req, { next: req.query.next ?? '/', demoPassword: config.demoPassword, errorKey: null }));
});

webRouter.post(
  '/login',
  asyncHandler(async (req, res) => {
    const email = String(req.body.email ?? '');
    const password = String(req.body.password ?? '');
    const next = typeof req.body.next === 'string' && req.body.next.startsWith('/') ? req.body.next : null;

    const user = await findUserByEmail(email);
    if (!user || !(await verifyPassword(password, user.passwordHash))) {
      res.status(401).render('login', base(req, {
        next: next ?? '/',
        demoPassword: config.demoPassword,
        errorKey: 'auth.login.errorInvalid',
      }));
      return;
    }
    res.cookie(config.cookieName, signToken({ sub: user.id, admin: user.isPlatformAdmin }), {
      httpOnly: true,
      sameSite: 'lax',
      secure: config.isProd,
      maxAge: config.tokenTtlSeconds * 1000,
    });

    if (next) return res.redirect(next);
    if (user.isPlatformAdmin) return res.redirect('/admin');

    const memberships = await membershipsForUser(user.id);
    if (memberships.length > 0) return res.redirect(`/dashboard?tenant=${memberships[0].tenantId}`);
    return res.redirect('/account');
  }),
);

webRouter.post('/logout', (_req, res) => {
  res.clearCookie(config.cookieName);
  res.redirect('/');
});

webRouter.get('/register', (req, res) => {
  res.render('register', base(req, { next: req.query.next ?? '/account', errorKey: null }));
});

webRouter.post(
  '/register',
  asyncHandler(async (req, res) => {
    const name = String(req.body.name ?? '').trim();
    const email = String(req.body.email ?? '').trim();
    const password = String(req.body.password ?? '');
    if (name.length < 2 || !email.includes('@') || password.length < 8) {
      res.status(422).render('register', base(req, { next: '/account', errorKey: 'auth.register.errorFields' }));
      return;
    }
    if (await findUserByEmail(email)) {
      res.status(409).render('register', base(req, { next: '/account', errorKey: 'auth.register.errorExists' }));
      return;
    }
    const user = await createUser({ email, passwordHash: await hashPassword(password), name });
    res.cookie(config.cookieName, signToken({ sub: user.id, admin: false }), {
      httpOnly: true,
      sameSite: 'lax',
      secure: config.isProd,
      maxAge: config.tokenTtlSeconds * 1000,
    });
    res.redirect('/account?ok=flash.accountCreated');
  }),
);

webRouter.get('/onboarding', (req, res) => {
  res.render('onboarding', base(req, { errorKey: null }));
});

webRouter.post(
  '/onboarding',
  asyncHandler(async (req, res) => {
    try {
      const { tenant } = await registerTenant({
        businessName: String(req.body.businessName ?? ''),
        contactName: String(req.body.contactName ?? ''),
        email: String(req.body.email ?? ''),
        password: String(req.body.password ?? ''),
        phone: req.body.phone ? String(req.body.phone) : null,
        city: req.body.city ? String(req.body.city) : null,
      });
      const user = await findUserByEmail(String(req.body.email));
      if (user) {
        res.cookie(config.cookieName, signToken({ sub: user.id, admin: user.isPlatformAdmin }), {
          httpOnly: true,
          sameSite: 'lax',
          secure: config.isProd,
          maxAge: config.tokenTtlSeconds * 1000,
        });
      }
      res.redirect(`/pending?tenant=${tenant.id}`);
    } catch (error) {
      res.status(400).render('onboarding', base(req, { errorKey: errKey(error) }));
    }
  }),
);

webRouter.get(
  '/pending',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const tenantId = typeof req.query.tenant === 'string' ? req.query.tenant : null;
    const tenant = tenantId ? await findTenantWithBilling(tenantId) : null;
    res.render('pending', base(req, { tenant }));
  }),
);

webRouter.get(
  '/invite/:token',
  asyncHandler(async (req, res) => {
    const invite = await findInviteByToken(req.params.token);
    if (!invite) throw new NotFoundError('Invite not found');
    res.render('invite', base(req, { invite, errorKey: null }));
  }),
);

webRouter.post(
  '/invite/:token',
  asyncHandler(async (req, res) => {
    const invite = await findInviteByToken(req.params.token);
    if (!invite) throw new NotFoundError('Invite not found');
    try {
      const { user } = await acceptInvite({
        token: req.params.token,
        password: String(req.body.password ?? ''),
        name: req.body.name ? String(req.body.name) : undefined,
      });
      res.cookie(config.cookieName, signToken({ sub: user.id, admin: user.isPlatformAdmin }), {
        httpOnly: true,
        sameSite: 'lax',
        secure: config.isProd,
        maxAge: config.tokenTtlSeconds * 1000,
      });
      res.redirect(`/dashboard?tenant=${invite.tenantId}&ok=flash.joinedTeam`);
    } catch (error) {
      res.status(400).render('invite', base(req, { invite, errorKey: errKey(error) }));
    }
  }),
);

/* ---------------------------------------------------------- super admin UI */

webRouter.get(
  '/admin',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    if (!req.auth!.isPlatformAdmin) throw new ForbiddenError('Platform admin access required');
    const [analytics, tenants] = await Promise.all([adminAnalytics(), listTenantsWithBilling()]);
    res.render('admin/index', base(req, { analytics, tenants }));
  }),
);

webRouter.post(
  '/admin/tenants/:tenantId/:action',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    if (!req.auth!.isPlatformAdmin) throw new ForbiddenError('Platform admin access required');
    const map: Record<string, string> = { approve: 'approved', reject: 'rejected', suspend: 'suspended', activate: 'approved' };
    const status = map[String(req.params.action)];
    if (!status) throw new NotFoundError('Unknown action');
    await setTenantStatus(req.params.tenantId, status, req.auth!.userId);
    const flashKey = status === 'suspended' ? 'flash.tenantSuspended' : status === 'rejected' ? 'flash.tenantRejected' : 'flash.tenantApproved';
    res.redirect(`/admin?ok=${flashKey}`);
  }),
);

webRouter.post(
  '/admin/tenants/:tenantId/commission',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    if (!req.auth!.isPlatformAdmin) throw new ForbiddenError('Platform admin access required');
    const rate = Number(req.body.commissionRate);
    if (!Number.isFinite(rate) || rate < 0 || rate > 0.5) {
      res.redirect('/admin?err=err.VALIDATION_ERROR');
      return;
    }
    await updateTenantCommission(req.params.tenantId, rate, req.auth!.userId);
    res.redirect('/admin?ok=flash.commissionUpdated');
  }),
);

webRouter.post(
  '/admin/tenants/:tenantId/subscription',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    if (!req.auth!.isPlatformAdmin) throw new ForbiddenError('Platform admin access required');
    try {
      await setTenantPlan({
        tenantId: req.params.tenantId,
        planCode: String(req.body.planCode ?? ''),
        period: req.body.period === 'annual' ? 'annual' : 'monthly',
        status: req.body.status === 'expired' ? 'expired' : 'active',
      });
      res.redirect('/admin?ok=flash.subscriptionUpdated');
    } catch (error) {
      res.redirect(`/admin?err=${errKey(error)}`);
    }
  }),
);

webRouter.get(
  '/admin/halls',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    if (!req.auth!.isPlatformAdmin) throw new ForbiddenError('Platform admin access required');
    res.render('admin/halls', base(req, { halls: await adminListHalls() }));
  }),
);

webRouter.get(
  '/admin/bookings',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    if (!req.auth!.isPlatformAdmin) throw new ForbiddenError('Platform admin access required');
    res.render('admin/bookings', base(req, { bookings: await adminListBookings() }));
  }),
);

webRouter.get(
  '/admin/plans',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    if (!req.auth!.isPlatformAdmin) throw new ForbiddenError('Platform admin access required');
    const plans = await listPlans();
    res.render('admin/plans', base(req, { plans: plans.map((p) => ({ ...p, features: parseJsonArray(p.features) })) }));
  }),
);

/* -------------------------------------------------------- tenant dashboard */

webRouter.get(
  '/dashboard',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const memberships = await membershipsForUser(req.auth!.userId);
    const tenantId = typeof req.query.tenant === 'string' ? req.query.tenant : null;

    if (!tenantId) {
      if (memberships.length === 1) {
        res.redirect(`/dashboard?tenant=${memberships[0].tenantId}`);
        return;
      }
      res.render('dashboard/pick', base(req, { memberships }));
      return;
    }

    const ctx = await loadTenant(req, tenantId);
    const [halls, bookings, customers, members] = await Promise.all([
      ctx.scope.hall.findMany({ orderBy: { createdAt: 'desc' } }),
      ctx.scope.booking.findMany({
        include: { hall: { select: { name: true } }, customer: true },
        orderBy: { createdAt: 'desc' },
        take: 10,
      }),
      ctx.scope.customer.count(),
      ctx.scope.membership.count(),
    ]);
    const gmv = await ctx.scope.booking.aggregate({
      _sum: { totalCents: true },
      where: { status: { in: ['confirmed', 'completed'] } },
    });

    res.render('dashboard/index', base(req, {
      ctx,
      halls,
      bookings,
      counts: { halls: halls.length, customers, members },
      gmvCents: gmv._sum.totalCents ?? 0,
      memberships,
    }));
  }),
);

webRouter.get(
  '/dashboard/halls',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.query.tenant ?? ''));
    requireCan(req, ctx, 'hall:read');
    const halls = await ctx.scope.hall.findMany({ orderBy: { createdAt: 'desc' } });
    res.render('dashboard/halls', base(req, { ctx, halls }));
  }),
);

webRouter.post(
  '/dashboard/halls',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.body.tenant ?? ''));
    requireCan(req, ctx, 'hall:create');
    const tenantId = ctx.tenant.id;
    try {
      const count = await ctx.scope.hall.count();
      if (ctx.entitlements.maxHalls > 0 && count >= ctx.entitlements.maxHalls) {
        throw new AppError(402, 'PLAN_LIMIT_REACHED', `Your plan allows ${ctx.entitlements.maxHalls} hall(s)`);
      }
      const name = String(req.body.name ?? '');
      const slug = name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '').slice(0, 40);
      if (await ctx.scope.hall.findFirst({ where: { slug } })) {
        throw new AppError(409, 'SLUG_TAKEN', 'A hall with that name already exists');
      }
      await ctx.scope.hall.create({
        data: {
          name,
          slug,
          city: String(req.body.city ?? ''),
          address: String(req.body.address ?? ''),
          description: String(req.body.description ?? ''),
          capacity: Number(req.body.capacity ?? 0),
          basePriceCents: Math.round(Number(req.body.price ?? 0) * 100),
          status: 'draft',
          amenities: toJson(
            String(req.body.amenities ?? '')
              .split(',')
              .map((a) => a.trim())
              .filter(Boolean),
          ),
        },
      });
      res.redirect(`/dashboard/halls?tenant=${tenantId}&ok=flash.hallCreated`);
    } catch (error) {
      res.redirect(`/dashboard/halls?tenant=${tenantId}&err=${errKey(error)}`);
    }
  }),
);

webRouter.post(
  '/dashboard/halls/:hallId/publish',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.body.tenant ?? ''));
    requireCan(req, ctx, 'hall:publish');
    if (!hasFeature(ctx.entitlements, 'public_listing')) {
      res.redirect(`/dashboard/halls?tenant=${ctx.tenant.id}&err=err.PLAN_LIMIT_REACHED`);
      return;
    }
    const status = req.body.status === 'hidden' ? 'hidden' : 'published';
    await ctx.scope.hall.update({ where: { id: req.params.hallId }, data: { status } });
    res.redirect(`/dashboard/halls?tenant=${ctx.tenant.id}&ok=${status === 'hidden' ? 'flash.hallHidden' : 'flash.hallPublished'}`);
  }),
);

webRouter.post(
  '/dashboard/halls/:hallId/delete',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.body.tenant ?? ''));
    requireCan(req, ctx, 'hall:delete');
    await ctx.scope.hall.delete({ where: { id: req.params.hallId } });
    res.redirect(`/dashboard/halls?tenant=${ctx.tenant.id}&ok=flash.hallDeleted`);
  }),
);

webRouter.get(
  '/dashboard/bookings',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.query.tenant ?? ''));
    requireCan(req, ctx, 'booking:read');
    const bookings = await ctx.scope.booking.findMany({
      include: { hall: { select: { name: true } }, customer: true },
      orderBy: { createdAt: 'desc' },
    });
    res.render('dashboard/bookings', base(req, { ctx, bookings }));
  }),
);

webRouter.post(
  '/dashboard/bookings/:bookingId/status',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.body.tenant ?? ''));
    requireCan(req, ctx, 'booking:update');
    const status = String(req.body.status ?? '');
    try {
      if (status === 'cancelled') requireCan(req, ctx, 'booking:cancel');
      if (!['pending', 'confirmed', 'cancelled', 'completed'].includes(status)) {
        throw new AppError(422, 'VALIDATION_ERROR', 'Unknown status');
      }
      await ctx.scope.booking.update({ where: { id: req.params.bookingId }, data: { status } });
      res.redirect(`/dashboard/bookings?tenant=${ctx.tenant.id}&ok=flash.bookingUpdated`);
    } catch (error) {
      res.redirect(`/dashboard/bookings?tenant=${ctx.tenant.id}&err=${errKey(error)}`);
    }
  }),
);

webRouter.get(
  '/dashboard/customers',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.query.tenant ?? ''));
    requireCan(req, ctx, 'customer:read');
    const customers = await ctx.scope.customer.findMany({ orderBy: { createdAt: 'desc' } });
    res.render('dashboard/customers', base(req, { ctx, customers }));
  }),
);

webRouter.post(
  '/dashboard/customers',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.body.tenant ?? ''));
    requireCan(req, ctx, 'customer:write');
    try {
      const email = String(req.body.email ?? '').toLowerCase();
      if (await ctx.scope.customer.findFirst({ where: { email } })) {
        throw new AppError(409, 'CUSTOMER_EXISTS', 'That customer already exists in this business');
      }
      await ctx.scope.customer.create({
        data: {
          name: String(req.body.name ?? ''),
          email,
          phone: req.body.phone ? String(req.body.phone) : null,
          notes: String(req.body.notes ?? ''),
        },
      });
      res.redirect(`/dashboard/customers?tenant=${ctx.tenant.id}&ok=flash.customerAdded`);
    } catch (error) {
      res.redirect(`/dashboard/customers?tenant=${ctx.tenant.id}&err=${errKey(error)}`);
    }
  }),
);

webRouter.get(
  '/dashboard/employees',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.query.tenant ?? ''));
    requireCan(req, ctx, 'tenant:read');
    const [members, invites] = await Promise.all([
      ctx.scope.membership.findMany({
        include: { user: { select: { id: true, name: true, email: true } } },
        orderBy: { createdAt: 'asc' },
      }),
      ctx.scope.invite.findMany({ where: { status: 'pending' }, orderBy: { createdAt: 'desc' } }),
    ]);
    res.render('dashboard/employees', base(req, { ctx, members, invites }));
  }),
);

webRouter.post(
  '/dashboard/employees/invite',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.body.tenant ?? ''));
    requireCan(req, ctx, 'tenant:manage_members');
    if (!hasFeature(ctx.entitlements, 'staff_accounts')) {
      res.redirect(`/dashboard/employees?tenant=${ctx.tenant.id}&err=err.PLAN_LIMIT_REACHED`);
      return;
    }
    try {
      const invite = await inviteEmployee({
        tenantId: ctx.tenant.id,
        email: String(req.body.email ?? ''),
        role: req.body.role === 'tenant_manager' ? 'tenant_manager' : 'tenant_staff',
        invitedByUserId: req.auth!.userId,
      });
      res.redirect(`/dashboard/employees?tenant=${ctx.tenant.id}&ok=flash.inviteCreated&arg=${encodeURIComponent(`/invite/${invite.token}`)}`);
    } catch (error) {
      res.redirect(`/dashboard/employees?tenant=${ctx.tenant.id}&err=${errKey(error)}`);
    }
  }),
);

webRouter.post(
  '/dashboard/employees/:memberId/remove',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.body.tenant ?? ''));
    requireCan(req, ctx, 'tenant:manage_members');
    try {
      const member = await ctx.scope.membership.findFirstOrThrow({ where: { id: req.params.memberId } });
      if (member.role === 'tenant_owner') {
        throw new AppError(403, 'OWNER_IMMUTABLE', 'The owner cannot be removed');
      }
      await ctx.scope.membership.delete({ where: { id: member.id } });
      res.redirect(`/dashboard/employees?tenant=${ctx.tenant.id}&ok=flash.memberRemoved`);
    } catch (error) {
      res.redirect(`/dashboard/employees?tenant=${ctx.tenant.id}&err=${errKey(error)}`);
    }
  }),
);

webRouter.get(
  '/dashboard/settings',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.query.tenant ?? ''));
    requireCan(req, ctx, 'tenant:read');
    res.render('dashboard/settings', base(req, {
      ctx,
      branding: parseJsonObject(ctx.tenant.branding, {}),
      settings: parseJsonObject(ctx.tenant.settings, {}),
      canEdit: can(req, ctx, 'tenant:update'),
      canBrand: hasFeature(ctx.entitlements, 'custom_branding'),
    }));
  }),
);

webRouter.post(
  '/dashboard/settings',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.body.tenant ?? ''));
    requireCan(req, ctx, 'tenant:update');
    const data: Record<string, unknown> = {};
    if (req.body.tagline !== undefined) {
      if (!hasFeature(ctx.entitlements, 'custom_branding')) {
        res.redirect(`/dashboard/settings?tenant=${ctx.tenant.id}&err=err.PLAN_LIMIT_REACHED`);
        return;
      }
      data.branding = toJson({
        ...parseJsonObject(ctx.tenant.branding, {}),
        tagline: String(req.body.tagline).slice(0, 160),
        ...(req.body.primaryColor ? { primaryColor: String(req.body.primaryColor) } : {}),
      });
    }
    if (req.body.currency) {
      data.settings = toJson({
        ...parseJsonObject(ctx.tenant.settings, {}),
        currency: String(req.body.currency).slice(0, 6),
        cancellationPolicy: String(req.body.cancellationPolicy ?? '').slice(0, 2000),
      });
    }
    if (Object.keys(data).length > 0) await ctx.scope.update(data);
    res.redirect(`/dashboard/settings?tenant=${ctx.tenant.id}&ok=flash.settingsSaved`);
  }),
);

webRouter.get(
  '/dashboard/analytics',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    const ctx = await loadTenant(req, String(req.query.tenant ?? ''));
    requireCan(req, ctx, 'analytics:read');
    if (!hasFeature(ctx.entitlements, 'analytics')) {
      res.redirect(`/dashboard?tenant=${ctx.tenant.id}&err=err.PLAN_LIMIT_REACHED`);
      return;
    }
    const byStatus = await ctx.scope.booking.groupBy({ by: ['status'], _count: { _all: true } });
    const gmv = await ctx.scope.booking.aggregate({
      _sum: { totalCents: true },
      where: { status: { in: ['confirmed', 'completed'] } },
    });
    res.render('dashboard/analytics', base(req, {
      ctx,
      byStatus: byStatus.map((row: any) => ({ status: row.status, count: row._count._all })),
      gmvCents: gmv._sum.totalCents ?? 0,
      halls: await ctx.scope.hall.count(),
      customers: await ctx.scope.customer.count(),
    }));
  }),
);

/* Admin tenant drill-down (also used by the tenant list "view" link). */
webRouter.get(
  '/admin/tenants/:tenantId',
  asyncHandler(async (req, res) => {
    if (!needsUser(req, res)) return;
    if (!req.auth!.isPlatformAdmin) throw new ForbiddenError('Platform admin access required');
    const tenant = await adminTenantDetail(req.params.tenantId);
    if (!tenant) throw new NotFoundError('Tenant not found');
    res.render('admin/tenant', base(req, { tenant, plans: await listPlans() }));
  }),
);
