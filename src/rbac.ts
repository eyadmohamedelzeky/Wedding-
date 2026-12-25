/**
 * Declarative RBAC.
 *
 * Roles are scoped per tenant (Membership.role), so the same user can be an owner
 * in one tenant and staff in another. Routes declare the permission they need and
 * middleware/tenant.ts enforces it - there are no ad-hoc role checks in handlers.
 * The platform super admin is a separate flag on User and never relies on a tenant
 * role.
 */

export const TENANT_ROLES = ['tenant_owner', 'tenant_manager', 'tenant_staff'] as const;
export type TenantRole = (typeof TENANT_ROLES)[number];

export const PERMISSIONS = [
  'tenant:read',
  'tenant:update',
  'tenant:manage_members',
  'tenant:billing',
  'hall:read',
  'hall:create',
  'hall:update',
  'hall:delete',
  'hall:publish',
  'package:read',
  'package:write',
  'service:read',
  'service:write',
  'offer:read',
  'offer:write',
  'booking:read',
  'booking:create',
  'booking:update',
  'booking:cancel',
  'customer:read',
  'customer:write',
  'analytics:read',
] as const;
export type Permission = (typeof PERMISSIONS)[number];

const OWNER: Permission[] = [...PERMISSIONS];

const MANAGER: Permission[] = PERMISSIONS.filter(
  (p) =>
    ![
      'tenant:update',
      'tenant:manage_members',
      'tenant:billing',
      'hall:delete',
    ].includes(p),
);

const STAFF: Permission[] = [
  'tenant:read',
  'hall:read',
  'package:read',
  'service:read',
  'offer:read',
  'booking:read',
  'booking:update',
  'customer:read',
];

export const ROLE_PERMISSIONS: Record<TenantRole, Permission[]> = {
  tenant_owner: OWNER,
  tenant_manager: MANAGER,
  tenant_staff: STAFF,
};

export const ROLE_LABELS: Record<TenantRole, string> = {
  tenant_owner: 'Owner',
  tenant_manager: 'Manager',
  tenant_staff: 'Staff',
};

export const PERMISSION_LABELS: Record<Permission, string> = {
  'tenant:read': 'View business profile',
  'tenant:update': 'Edit business profile, branding and settings',
  'tenant:manage_members': 'Invite and manage employees',
  'tenant:billing': 'Manage subscription and billing',
  'hall:read': 'View halls',
  'hall:create': 'Create halls',
  'hall:update': 'Edit halls',
  'hall:delete': 'Delete halls',
  'hall:publish': 'Publish / unpublish halls',
  'package:read': 'View packages',
  'package:write': 'Create and edit packages',
  'service:read': 'View services',
  'service:write': 'Create and edit services',
  'offer:read': 'View offers',
  'offer:write': 'Create and edit offers',
  'booking:read': 'View bookings',
  'booking:create': 'Create bookings',
  'booking:update': 'Update bookings',
  'booking:cancel': 'Cancel bookings',
  'customer:read': 'View customers',
  'customer:write': 'Create and edit customers',
  'analytics:read': 'View analytics',
};

export function isTenantRole(value: string): value is TenantRole {
  return (TENANT_ROLES as readonly string[]).includes(value);
}

export function roleHasPermission(role: string, permission: Permission): boolean {
  if (!isTenantRole(role)) return false;
  return ROLE_PERMISSIONS[role].includes(permission);
}

export function permissionsFor(role: string): Permission[] {
  return isTenantRole(role) ? ROLE_PERMISSIONS[role] : [];
}
