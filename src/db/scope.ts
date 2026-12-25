import { prisma } from './client';
import { MissingTenantContextError, NotFoundError } from '../lib/errors';

/**
 * The only sanctioned path to tenant-owned data.
 *
 * Every read/write helper below force-injects `tenantId`, so a caller cannot
 * forget the filter and cannot override it. Rows that belong to another tenant
 * are invisible: an update/delete against a foreign id affects 0 rows and raises
 * NotFoundError, which is what a genuinely missing id raises too.
 *
 * The raw Prisma client is not exported from this module, and the HTTP layer is
 * only ever handed a TenantScope (see middleware/tenant.ts), so controllers have
 * no way to reach unscoped tenant data.
 */

export const TENANT_SCOPED_MODELS = [
  'hall',
  'package',
  'service',
  'offer',
  'booking',
  'customer',
  'membership',
  'employeeInvite',
  'subscription',
  'auditLog',
] as const;

export type TenantScopedModel = (typeof TENANT_SCOPED_MODELS)[number];

type Args = {
  where?: Record<string, unknown>;
  data?: Record<string, unknown> | Record<string, unknown>[];
  [key: string]: unknown;
};

class ScopedModel {
  constructor(
    private readonly model: TenantScopedModel,
    private readonly tenantId: string,
  ) {}

  private get delegate(): any {
    return (prisma as any)[this.model];
  }

  /** tenantId is applied last so a caller-supplied value can never win. */
  private scoped(where: Record<string, unknown> = {}): Record<string, unknown> {
    return { ...where, tenantId: this.tenantId };
  }

  findMany(args: Args = {}): Promise<any[]> {
    return this.delegate.findMany({ ...args, where: this.scoped(args.where) });
  }

  findFirst(args: Args = {}): Promise<any | null> {
    return this.delegate.findFirst({ ...args, where: this.scoped(args.where) });
  }

  async findFirstOrThrow(args: Args = {}): Promise<any> {
    const row = await this.findFirst(args);
    if (!row) throw new NotFoundError();
    return row;
  }

  count(args: Args = {}): Promise<number> {
    return this.delegate.count({ ...args, where: this.scoped(args.where) });
  }

  aggregate(args: Args = {}): Promise<any> {
    return this.delegate.aggregate({ ...args, where: this.scoped(args.where) });
  }

  groupBy(args: Args = {}): Promise<any[]> {
    return this.delegate.groupBy({ ...args, where: this.scoped(args.where) });
  }

  create(args: Args): Promise<any> {
    return this.delegate.create({ data: { ...(args.data as object), tenantId: this.tenantId } });
  }

  createMany(args: Args): Promise<any> {
    const data = Array.isArray(args.data) ? args.data : [args.data];
    return this.delegate.createMany({
      data: data.map((row) => ({ ...row, tenantId: this.tenantId })),
    });
  }

  /** Update by predicate; 0 matched rows means "not in this tenant" -> 404. */
  async update(args: Args): Promise<any> {
    const result = await this.delegate.updateMany({
      where: this.scoped(args.where),
      data: args.data,
    });
    if (result.count === 0) throw new NotFoundError();
    return this.findFirstOrThrow({ where: args.where });
  }

  async delete(args: Args = {}): Promise<void> {
    const result = await this.delegate.deleteMany({ where: this.scoped(args.where) });
    if (result.count === 0) throw new NotFoundError();
  }

  deleteMany(args: Args = {}): Promise<{ count: number }> {
    return this.delegate.deleteMany({ where: this.scoped(args.where) });
  }
}

export class TenantScope {
  readonly tenantId: string;
  readonly hall: ScopedModel;
  readonly package: ScopedModel;
  readonly service: ScopedModel;
  readonly offer: ScopedModel;
  readonly booking: ScopedModel;
  readonly customer: ScopedModel;
  readonly membership: ScopedModel;
  readonly invite: ScopedModel;
  readonly subscription: ScopedModel;
  readonly auditLog: ScopedModel;

  constructor(tenantId?: string | null) {
    if (!tenantId || typeof tenantId !== 'string' || tenantId.trim() === '') {
      throw new MissingTenantContextError();
    }
    this.tenantId = tenantId;
    this.hall = new ScopedModel('hall', tenantId);
    this.package = new ScopedModel('package', tenantId);
    this.service = new ScopedModel('service', tenantId);
    this.offer = new ScopedModel('offer', tenantId);
    this.booking = new ScopedModel('booking', tenantId);
    this.customer = new ScopedModel('customer', tenantId);
    this.membership = new ScopedModel('membership', tenantId);
    this.invite = new ScopedModel('employeeInvite', tenantId);
    this.subscription = new ScopedModel('subscription', tenantId);
    this.auditLog = new ScopedModel('auditLog', tenantId);
  }

  /** The tenant row itself (read of own record only). */
  get(): Promise<any> {
    return prisma.tenant.findUnique({ where: { id: this.tenantId } });
  }

  update(data: Record<string, unknown>): Promise<any> {
    return prisma.tenant.update({ where: { id: this.tenantId }, data });
  }

  /** Billing state for this tenant (used by the feature gate). */
  billing(): Promise<any | null> {
    return prisma.subscription.findFirst({
      where: { tenantId: this.tenantId },
      include: { plan: true },
      orderBy: { currentPeriodEnd: 'desc' },
    });
  }
}

export function tenantScope(tenantId?: string | null): TenantScope {
  return new TenantScope(tenantId);
}
