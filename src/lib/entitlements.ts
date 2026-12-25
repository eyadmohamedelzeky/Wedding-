import type { Plan, Subscription, Tenant } from '@prisma/client';
import { parseJsonArray } from './json';

export type BillingSubscription = Subscription & { plan: Plan };
export type TenantWithBilling = Tenant & { subscriptions: BillingSubscription[] };

export type Entitlements = {
  tenantId: string;
  tenantStatus: string;
  planCode: string;
  planName: string;
  subscriptionStatus: string;
  period: string | null;
  features: string[];
  maxHalls: number;
  maxEmployees: number;
  currentPeriodEnd: Date | null;
  trialEndsAt: Date | null;
  /** Subscription is inside its paid/trial window. */
  isLive: boolean;
  /** Live AND the tenant is approved: the tenant may serve public traffic. */
  isPubliclyLive: boolean;
};

const NONE: Omit<Entitlements, 'tenantId' | 'tenantStatus'> = {
  planCode: 'none',
  planName: 'No plan',
  subscriptionStatus: 'none',
  period: null,
  features: [],
  maxHalls: 0,
  maxEmployees: 0,
  currentPeriodEnd: null,
  trialEndsAt: null,
  isLive: false,
  isPubliclyLive: false,
};

/**
 * Resolve what a tenant may do right now.
 *
 * An expired / cancelled / lapsed subscription yields zero features and zero
 * limits, which is what the plan-gate middleware reads, so an expired tenant
 * loses plan-gated features instead of keeping them by accident.
 */
export function entitlementsFor(tenant: TenantWithBilling, now: Date = new Date()): Entitlements {
  const subscription = [...tenant.subscriptions].sort(
    (a, b) => b.currentPeriodEnd.getTime() - a.currentPeriodEnd.getTime(),
  )[0];

  if (!subscription) {
    return { ...NONE, tenantId: tenant.id, tenantStatus: tenant.status };
  }

  const lapsed =
    subscription.status === 'expired' ||
    subscription.status === 'canceled' ||
    subscription.currentPeriodEnd.getTime() <= now.getTime();

  const features = lapsed ? [] : parseJsonArray(subscription.plan.features);

  return {
    tenantId: tenant.id,
    tenantStatus: tenant.status,
    planCode: subscription.plan.code,
    planName: subscription.plan.name,
    subscriptionStatus: lapsed ? 'expired' : subscription.status,
    period: subscription.period,
    features,
    maxHalls: lapsed ? 0 : subscription.plan.maxHalls,
    maxEmployees: lapsed ? 0 : subscription.plan.maxEmployees,
    currentPeriodEnd: subscription.currentPeriodEnd,
    trialEndsAt: subscription.trialEndsAt,
    isLive: !lapsed,
    isPubliclyLive: !lapsed && tenant.status === 'approved',
  };
}

export function hasFeature(entitlements: Entitlements, feature: string): boolean {
  return entitlements.isLive && entitlements.features.includes(feature);
}
