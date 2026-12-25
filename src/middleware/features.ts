import type { NextFunction, Request, Response } from 'express';
import { hasFeature } from '../lib/entitlements';
import { PlanLimitError, UnauthorizedError } from '../lib/errors';

/**
 * Plan gate. Reads the entitlements resolved from the tenant's live subscription,
 * so an expired plan has no features and every gated route 402s.
 */
export function requireFeature(feature: string) {
  return (req: Request, _res: Response, next: NextFunction): void => {
    if (!req.auth) return next(new UnauthorizedError());
    if (req.auth.isPlatformAdmin) return next();
    const entitlements = req.entitlements;
    if (!entitlements || !hasFeature(entitlements, feature)) {
      return next(
        new PlanLimitError(`The "${feature}" feature is not included in your current plan`, {
          feature,
          plan: entitlements?.planCode ?? 'none',
          subscriptionStatus: entitlements?.subscriptionStatus ?? 'none',
        }),
      );
    }
    next();
  };
}
