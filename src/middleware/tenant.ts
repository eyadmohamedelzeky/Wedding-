import type { NextFunction, Request, Response } from 'express';
import { findMembership, findTenantWithBilling } from '../db/platform';
import { tenantScope } from '../db/scope';
import { asyncHandler } from '../lib/async';
import { entitlementsFor } from '../lib/entitlements';
import { ForbiddenError, NotFoundError, UnauthorizedError, ValidationError } from '../lib/errors';
import { isTenantRole, roleHasPermission, type Permission, type TenantRole } from '../rbac';

/**
 * Resolves tenant context for /api/tenants/:tenantId/* routes.
 *
 * Order matters: authentication, then tenant existence (404), then membership
 * (403). Everything downstream receives req.scope - a TenantScope bound to this
 * tenant - and never a raw database client.
 */
export const tenantContext = asyncHandler(async (req: Request, _res: Response, next: NextFunction) => {
  if (!req.auth) throw new UnauthorizedError();

  const tenantId =
    (req.params.tenantId as string | undefined) ||
    (typeof req.headers['x-tenant-id'] === 'string' ? (req.headers['x-tenant-id'] as string) : undefined);

  if (!tenantId) throw new ValidationError('tenantId is required');

  const tenant = await findTenantWithBilling(tenantId);
  if (!tenant) throw new NotFoundError('Tenant not found');

  const membership = await findMembership(tenant.id, req.auth.userId);

  if (!membership && !req.auth.isPlatformAdmin) {
    throw new ForbiddenError('You are not a member of this tenant', 'NOT_A_MEMBER');
  }
  if (membership && membership.status !== 'active') {
    throw new ForbiddenError('Your membership in this tenant is not active', 'MEMBERSHIP_INACTIVE');
  }

  req.tenant = tenant;
  req.membership = membership;
  req.tenantRole = membership && isTenantRole(membership.role) ? (membership.role as TenantRole) : null;
  req.entitlements = entitlementsFor(tenant);
  req.scope = tenantScope(tenant.id);
  next();
});

/**
 * Declarative permission gate. Platform admins pass (support access), tenant users
 * are checked against the RBAC matrix for the role they hold *in this tenant*.
 */
export function requirePermission(permission: Permission) {
  return (req: Request, _res: Response, next: NextFunction): void => {
    if (!req.auth) return next(new UnauthorizedError());
    if (req.auth.isPlatformAdmin) return next();
    const role = req.tenantRole ?? null;
    if (!role || !roleHasPermission(role, permission)) {
      return next(
        new ForbiddenError(`This action requires the "${permission}" permission`, 'PERMISSION_DENIED'),
      );
    }
    next();
  };
}

/** Convenience for handlers that need a guaranteed scope. */
export function scopeOf(req: Request) {
  if (!req.scope) throw new UnauthorizedError('Tenant context is missing');
  return req.scope;
}

/** Imperative form of requirePermission for conditional checks inside a handler. */
export function ensurePermission(req: Request, permission: Permission): void {
  if (req.auth?.isPlatformAdmin) return;
  const role = req.tenantRole ?? null;
  if (!role || !roleHasPermission(role, permission)) {
    throw new ForbiddenError(`This action requires the "${permission}" permission`, 'PERMISSION_DENIED');
  }
}
