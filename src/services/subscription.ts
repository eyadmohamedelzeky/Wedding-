import { findPlanByCode, findTenantWithBilling } from '../db/platform';
import { tenantScope } from '../db/scope';
import { NotFoundError } from '../lib/errors';

export type BillingPeriod = 'monthly' | 'annual';

function addPeriod(from: Date, period: BillingPeriod): Date {
  const next = new Date(from);
  if (period === 'annual') next.setFullYear(next.getFullYear() + 1);
  else next.setMonth(next.getMonth() + 1);
  return next;
}

/**
 * Put a tenant on a plan (used by the super admin and by a renewal job). Existing
 * subscription rows are updated in place so history stays single-row per tenant.
 */
export async function setTenantPlan(input: {
  tenantId: string;
  planCode: string;
  period?: BillingPeriod;
  status?: 'trialing' | 'active' | 'past_due' | 'expired' | 'canceled';
}) {
  const tenant = await findTenantWithBilling(input.tenantId);
  if (!tenant) throw new NotFoundError('Tenant not found');
  const plan = await findPlanByCode(input.planCode);
  if (!plan) throw new NotFoundError('Plan not found');

  const period: BillingPeriod = input.period ?? 'monthly';
  const now = new Date();
  const current = tenant.subscriptions.sort(
    (a, b) => b.currentPeriodEnd.getTime() - a.currentPeriodEnd.getTime(),
  )[0];

  const scope = tenantScope(tenant.id);
  const data = {
    planId: plan.id,
    period,
    status: input.status ?? 'active',
    currentPeriodStart: now,
    currentPeriodEnd: addPeriod(now, period),
  };

  const subscription = current
    ? await scope.subscription.update({ where: { id: current.id }, data })
    : await scope.subscription.create({ data });

  await scope.auditLog.create({
    data: {
      action: 'subscription.updated',
      entity: 'subscription',
      entityId: subscription.id,
      meta: JSON.stringify({ planCode: plan.code, period, status: data.status }),
    },
  });

  return subscription;
}

export function renewTenant(tenantId: string, period: BillingPeriod = 'monthly') {
  return setTenantPlan({ tenantId, planCode: 'professional', period });
}
