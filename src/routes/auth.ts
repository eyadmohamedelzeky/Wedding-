import { Router } from 'express';
import { findUserByEmail, membershipsForUser } from '../db/platform';
import { asyncHandler } from '../lib/async';
import { entitlementsFor } from '../lib/entitlements';
import { ConflictError, NotFoundError, UnauthorizedError } from '../lib/errors';
import { hashPassword, verifyPassword } from '../lib/password';
import { signToken } from '../lib/tokens';
import { createUser } from '../db/platform';
import { requireAuth } from '../middleware/auth';
import { acceptInviteSchema, loginSchema, registerSchema } from '../http/schemas';
import { acceptInvite } from '../services/onboarding';

export const authRouter = Router();

function publicUser(user: { id: string; email: string; name: string; isPlatformAdmin: boolean; phone: string | null }) {
  return {
    id: user.id,
    email: user.email,
    name: user.name,
    phone: user.phone,
    isPlatformAdmin: user.isPlatformAdmin,
  };
}

authRouter.post(
  '/register',
  asyncHandler(async (req, res) => {
    const body = registerSchema.parse(req.body);
    if (await findUserByEmail(body.email)) {
      throw new ConflictError('An account with this email already exists', 'EMAIL_TAKEN');
    }
    const user = await createUser({
      email: body.email,
      passwordHash: await hashPassword(body.password),
      name: body.name,
      phone: body.phone ?? null,
    });
    const token = signToken({ sub: user.id, admin: user.isPlatformAdmin });
    res.status(201).json({ token, user: publicUser(user), memberships: [] });
  }),
);

authRouter.post(
  '/login',
  asyncHandler(async (req, res) => {
    const body = loginSchema.parse(req.body);
    const user = await findUserByEmail(body.email);
    if (!user || !(await verifyPassword(body.password, user.passwordHash))) {
      throw new UnauthorizedError('Invalid email or password');
    }
    const memberships = await membershipsForUser(user.id);
    const token = signToken({ sub: user.id, admin: user.isPlatformAdmin });
    res.json({
      token,
      user: publicUser(user),
      memberships: memberships.map((m) => ({
        tenantId: m.tenantId,
        tenantName: m.tenant.name,
        tenantSlug: m.tenant.slug,
        tenantStatus: m.tenant.status,
        role: m.role,
        status: m.status,
        plan: entitlementsFor(m.tenant as any).planCode,
      })),
    });
  }),
);

authRouter.get(
  '/me',
  requireAuth,
  asyncHandler(async (req, res) => {
    const user = await findUserByEmail(req.auth!.email);
    if (!user) throw new NotFoundError('User not found');
    const memberships = await membershipsForUser(user.id);
    res.json({
      user: publicUser(user),
      memberships: memberships.map((m) => {
        const ent = entitlementsFor(m.tenant as any);
        return {
          tenantId: m.tenantId,
          tenantName: m.tenant.name,
          tenantSlug: m.tenant.slug,
          tenantStatus: m.tenant.status,
          role: m.role,
          status: m.status,
          entitlements: {
            plan: ent.planCode,
            subscriptionStatus: ent.subscriptionStatus,
            features: ent.features,
            currentPeriodEnd: ent.currentPeriodEnd,
          },
        };
      }),
    });
  }),
);

authRouter.post(
  '/accept-invite',
  asyncHandler(async (req, res) => {
    const body = acceptInviteSchema.parse(req.body);
    const { user, tenant } = await acceptInvite(body);
    const token = signToken({ sub: user.id, admin: user.isPlatformAdmin });
    res.status(201).json({
      token,
      user: publicUser(user),
      tenant: { id: tenant.id, name: tenant.name, slug: tenant.slug },
    });
  }),
);
