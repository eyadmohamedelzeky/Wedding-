/**
 * Typed application errors. The HTTP layer maps these to status + JSON body.
 * NotFoundError deliberately carries one generic message: a resource that exists
 * in another tenant and one that does not exist at all must look identical to the
 * caller (no existence leak, no 403-with-data).
 */
export class AppError extends Error {
  constructor(
    public readonly status: number,
    public readonly code: string,
    message: string,
    public readonly details?: unknown,
  ) {
    super(message);
    this.name = new.target.name;
  }
}

export class ValidationError extends AppError {
  constructor(message = 'Invalid request body', details?: unknown) {
    super(422, 'VALIDATION_ERROR', message, details);
  }
}

export class UnauthorizedError extends AppError {
  constructor(message = 'Authentication required') {
    super(401, 'UNAUTHENTICATED', message);
  }
}

export class ForbiddenError extends AppError {
  constructor(message = 'You do not have access to this resource', code = 'FORBIDDEN') {
    super(403, code, message);
  }
}

export class NotFoundError extends AppError {
  constructor(message = 'Resource not found') {
    super(404, 'NOT_FOUND', message);
  }
}

export class ConflictError extends AppError {
  constructor(message = 'Conflict', code = 'CONFLICT') {
    super(409, code, message);
  }
}

/** Plan/feature/limit gate. 402 so clients can prompt an upgrade. */
export class PlanLimitError extends AppError {
  constructor(message = 'Your current plan does not include this feature', details?: unknown) {
    super(402, 'PLAN_LIMIT_REACHED', message, details);
  }
}

/**
 * Thrown by the data layer when a tenant-owned query is attempted without tenant
 * context. This is a programming error, never a user error: it means code tried to
 * touch tenant data outside a TenantScope.
 */
export class MissingTenantContextError extends Error {
  constructor(message = 'Tenant context is required for this query') {
    super(message);
    this.name = 'MissingTenantContextError';
  }
}
