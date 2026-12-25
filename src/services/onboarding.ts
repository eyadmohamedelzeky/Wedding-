import { randomBytes } from 'node:crypto';
import { prisma } from '../db/client';
import { createUser, findPlanByCode, findTenantBySlug, findUserByEmail, findTenantWithBilling } from '../db/platform';
import { tenantScope } from '../db/scope';
import { ConflictError, NotFoundError, ValidationError } from '../lib/errors';
import { hashPassword } from '../lib/password';

export function slugify(value: string): string {
  return value
    .toLowerCase()
    .normalize('NFKD')
    .replace(/[^a-z0-9\s-]/g, '')
    .trim()
    .replace(/\s+/g, '-')
    .replace(/-+/g, '-')
    .slice(0, 40) || 'tenant';
}

async function uniqueSlug(base: string): Promise<string> {
  let candidate = slugify(base);
  let suffix = 1;
  while (await findTenantBySlug(candidate)) {
    suffix += 1;
    candidate = `${slugify(base)}-${suffix}`;
  }
  return candidate;
}

export type RegisterTenantInput = {
  businessName: string;
  contactName: string;
  email: string;
  password: string;
  phone?: string | null;
  city?: string | null;
};

/**
 * Tenant self-service onboarding. The tenant starts as `pending` with a trial
 * subscription; it cannot serve public traffic until a super admin approves it.
 */
export async function registerTenant(input: RegisterTenantInput) {
  const email = input.email.toLowerCase();
  if (await findUserByEmail(email)) {
    throw new ConflictError('An account with this email already exists', 'EMAIL_TAKEN');
  }
  const trialPlan = await findPlanByCode('free_trial');
  if (!trialPlan) throw new NotFoundError('Trial plan is not configured; run the seed');

  const slug = await uniqueSlug(input.businessName);
  const passwordHash = await hashPassword(input.password);
  const now = new Date();
  const trialEnd = new Date(now.getTime() + trialPlan.trialDays * 24 * 60 * 60 * 1000);

  const user = await createUser({
    email,
    passwordHash,
    name: input.contactName,
    phone: input.phone ?? null,
  });

  const tenant = await prisma.tenant.create({
    data: {
      name: input.businessName,
      slug,
      status: 'pending',
      contactEmail: email,
      contactPhone: input.phone ?? null,
      city: input.city ?? null,
      settings: JSON.stringify({ currency: 'EGP', locale: 'en', timezone: 'Africa/Cairo' }),
      branding: JSON.stringify({ primaryColor: '#7c3aed', logoUrl: null, tagline: '' }),
      memberships: { create: { userId: user.id, role: 'tenant_owner', status: 'active' } },
      subscriptions: {
        create: {
          planId: trialPlan.id,
          period: 'monthly',
          status: 'trialing',
          currentPeriodStart: now,
          currentPeriodEnd: trialEnd,
          trialEndsAt: trialEnd,
        },
      },
    },
  });

  await prisma.auditLog.create({
    data: {
      tenantId: tenant.id,
      actorUserId: user.id,
      action: 'tenant.registered',
      entity: 'tenant',
      entityId: tenant.id,
      meta: JSON.stringify({ slug, plan: trialPlan.code }),
    },
  });

  return { tenant, user };
}

export async function inviteEmployee(input: {
  tenantId: string;
  email: string;
  role: string;
  invitedByUserId: string;
}) {
  const scope = tenantScope(input.tenantId);
  const existing = await scope.membership.findFirst({
    where: { user: { email: input.email.toLowerCase() } },
  });
  if (existing) throw new ConflictError('That person is already a member of this tenant', 'ALREADY_MEMBER');

  const token = randomBytes(24).toString('hex');
  const invite = await scope.invite.create({
    data: {
      email: input.email.toLowerCase(),
      role: input.role,
      token,
      invitedByUserId: input.invitedByUserId,
      expiresAt: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
    },
  });
  return invite;
}

/** Accept an invite: creates the user if needed and activates the membership. */
export async function acceptInvite(input: { token: string; password: string; name?: string }) {
  const invite = await prisma.employeeInvite.findUnique({ where: { token: input.token } });
  if (!invite || invite.status !== 'pending') throw new NotFoundError('Invite not found');
  if (invite.expiresAt.getTime() < Date.now()) throw new ValidationError('This invite has expired');

  const tenant = await findTenantWithBilling(invite.tenantId);
  if (!tenant) throw new NotFoundError('Invite not found');

  let user = await findUserByEmail(invite.email);
  if (!user) {
    user = await createUser({
      email: invite.email,
      passwordHash: await hashPassword(input.password),
      name: input.name ?? invite.email.split('@')[0],
    });
  }

  const scope = tenantScope(invite.tenantId);
  const existing = await scope.membership.findFirst({ where: { userId: user.id } });
  if (!existing) {
    await scope.membership.create({ data: { userId: user.id, role: invite.role, status: 'active' } });
  }
  await scope.invite.update({ where: { id: invite.id }, data: { status: 'accepted' } });

  return { user, tenant };
}
