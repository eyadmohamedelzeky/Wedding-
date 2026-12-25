import type { Membership, Tenant } from '@prisma/client';
import type { Entitlements } from '../lib/entitlements';
import type { TenantScope } from '../db/scope';
import type { TenantRole } from '../rbac';

export type AuthContext = {
  userId: string;
  email: string;
  name: string;
  isPlatformAdmin: boolean;
};

declare global {
  namespace Express {
    interface Request {
      auth?: AuthContext;
      /** Set only by the tenant-context middleware. */
      scope?: TenantScope;
      tenant?: Tenant;
      entitlements?: Entitlements;
      membership?: Membership | null;
      tenantRole?: TenantRole | null;
    }
  }
}

export {};
