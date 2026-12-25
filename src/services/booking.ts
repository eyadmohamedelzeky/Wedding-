import { findTenantWithBilling } from '../db/platform';
import { tenantScope } from '../db/scope';
import { entitlementsFor, hasFeature } from '../lib/entitlements';
import { ConflictError, ForbiddenError, NotFoundError, PlanLimitError, ValidationError } from '../lib/errors';
import { percentOf } from '../lib/money';

export type CreateBookingInput = {
  tenantId: string;
  hallId: string;
  packageId?: string | null;
  eventDate: Date;
  guestCount: number;
  notes?: string;
  userId: string;
  customerName: string;
  customerEmail: string;
  customerPhone?: string | null;
  source?: 'public' | 'dashboard';
};

export type BookingQuote = {
  basePriceCents: number;
  discountPercent: number;
  totalCents: number;
  packageId: string | null;
};

function dayRange(date: Date): { start: Date; end: Date } {
  const start = new Date(date);
  start.setHours(0, 0, 0, 0);
  const end = new Date(start);
  end.setDate(end.getDate() + 1);
  return { start, end };
}

/** Server-side pricing. Client-supplied totals are ignored everywhere. */
export async function quoteBooking(
  tenantId: string,
  hall: { id: string; basePriceCents: number },
  packageId: string | null | undefined,
  eventDate: Date,
): Promise<BookingQuote> {
  const scope = tenantScope(tenantId);
  let basePriceCents = hall.basePriceCents;
  let resolvedPackageId: string | null = null;

  if (packageId) {
    const pkg = await scope.package.findFirst({ where: { id: packageId, hallId: hall.id, active: true } });
    if (!pkg) throw new NotFoundError('Package not found');
    basePriceCents = pkg.priceCents;
    resolvedPackageId = pkg.id;
  }

  const offers = await scope.offer.findMany({
    where: {
      active: true,
      OR: [{ hallId: hall.id }, { hallId: null }],
      startsAt: { lte: eventDate },
      endsAt: { gte: eventDate },
    },
  });
  const discountPercent = offers.reduce((max, o) => Math.max(max, o.discountPercent), 0);

  return {
    basePriceCents,
    discountPercent,
    totalCents: basePriceCents - percentOf(basePriceCents, discountPercent),
    packageId: resolvedPackageId,
  };
}

/**
 * Public booking. Enforces, in this order: tenant is approved + subscription live,
 * plan includes online_booking, hall is published and belongs to that tenant, the
 * date is free, the party fits, and the price is computed server-side.
 */
export async function createPublicBooking(input: CreateBookingInput) {
  const tenant = await findTenantWithBilling(input.tenantId);
  if (!tenant) throw new NotFoundError('Hall not found');

  const entitlements = entitlementsFor(tenant);
  if (!entitlements.isPubliclyLive) {
    throw new ForbiddenError('This business is not accepting bookings right now', 'TENANT_NOT_ACCEPTING');
  }
  if (!hasFeature(entitlements, 'online_booking')) {
    throw new PlanLimitError('Online booking is not enabled for this business', {
      feature: 'online_booking',
      plan: entitlements.planCode,
    });
  }

  const scope = tenantScope(tenant.id);
  const hall = await scope.hall.findFirst({ where: { id: input.hallId, status: 'published' } });
  if (!hall) throw new NotFoundError('Hall not found');

  if (input.guestCount < 1) throw new ValidationError('guestCount must be at least 1');
  if (input.guestCount > hall.capacity) {
    throw new ValidationError(`This hall seats up to ${hall.capacity} guests`);
  }

  const { start, end } = dayRange(input.eventDate);
  if (start.getTime() < Date.now() - 24 * 60 * 60 * 1000) {
    throw new ValidationError('eventDate must be in the future');
  }

  const clash = await scope.booking.findFirst({
    where: { hallId: hall.id, eventDate: { gte: start, lt: end }, status: { in: ['pending', 'confirmed'] } },
  });
  if (clash) throw new ConflictError('This hall is already booked on that date', 'DATE_UNAVAILABLE');

  const quote = await quoteBooking(tenant.id, hall, input.packageId, input.eventDate);

  const email = input.customerEmail.toLowerCase();
  let customer = await scope.customer.findFirst({ where: { email } });
  if (customer) {
    customer = await scope.customer.update({
      where: { id: customer.id },
      data: {
        name: input.customerName,
        phone: input.customerPhone ?? customer.phone,
        userId: input.userId,
      },
    });
  } else {
    customer = await scope.customer.create({
      data: {
        email,
        name: input.customerName,
        phone: input.customerPhone ?? null,
        userId: input.userId,
      },
    });
  }

  const booking = await scope.booking.create({
    data: {
      hallId: hall.id,
      customerId: customer.id,
      userId: input.userId,
      packageId: quote.packageId,
      eventDate: input.eventDate,
      guestCount: input.guestCount,
      totalCents: quote.totalCents,
      status: 'pending',
      source: input.source ?? 'public',
      notes: input.notes ?? '',
    },
  });

  await scope.auditLog.create({
    data: {
      actorUserId: input.userId,
      action: 'booking.created',
      entity: 'booking',
      entityId: booking.id,
      meta: JSON.stringify({ hallId: hall.id, totalCents: quote.totalCents, source: booking.source }),
    },
  });

  return { booking, hall, quote };
}

export const BOOKING_STATUSES = ['pending', 'confirmed', 'cancelled', 'completed'] as const;
export type BookingStatus = (typeof BOOKING_STATUSES)[number];

const ALLOWED_TRANSITIONS: Record<BookingStatus, BookingStatus[]> = {
  pending: ['confirmed', 'cancelled'],
  confirmed: ['completed', 'cancelled'],
  cancelled: [],
  completed: [],
};

export function assertTransition(from: string, to: BookingStatus): void {
  const allowed = ALLOWED_TRANSITIONS[from as BookingStatus] ?? [];
  if (!allowed.includes(to)) {
    throw new ConflictError(`Cannot move a booking from ${from} to ${to}`, 'INVALID_TRANSITION');
  }
}

/**
 * Booking created from a tenant dashboard (phone/walk-in). Same pricing and
 * availability rules as the public path, but it does not depend on the tenant being
 * publicly live - staff are already authenticated inside the tenant.
 */
export async function createStaffBooking(input: {
  tenantId: string;
  hallId: string;
  packageId?: string | null;
  eventDate: Date;
  guestCount: number;
  notes?: string;
  actorUserId: string;
  customer: { name: string; email: string; phone?: string | null };
}) {
  const scope = tenantScope(input.tenantId);
  const hall = await scope.hall.findFirst({ where: { id: input.hallId } });
  if (!hall) throw new NotFoundError('Hall not found');
  if (input.guestCount < 1) throw new ValidationError('guestCount must be at least 1');
  if (input.guestCount > hall.capacity) {
    throw new ValidationError(`This hall seats up to ${hall.capacity} guests`);
  }

  const { start, end } = dayRange(input.eventDate);
  const clash = await scope.booking.findFirst({
    where: { hallId: hall.id, eventDate: { gte: start, lt: end }, status: { in: ['pending', 'confirmed'] } },
  });
  if (clash) throw new ConflictError('This hall is already booked on that date', 'DATE_UNAVAILABLE');

  const quote = await quoteBooking(input.tenantId, hall, input.packageId, input.eventDate);
  const email = input.customer.email.toLowerCase();

  let customer = await scope.customer.findFirst({ where: { email } });
  customer = customer
    ? await scope.customer.update({
        where: { id: customer.id },
        data: { name: input.customer.name, phone: input.customer.phone ?? customer.phone },
      })
    : await scope.customer.create({
        data: { email, name: input.customer.name, phone: input.customer.phone ?? null },
      });

  const booking = await scope.booking.create({
    data: {
      hallId: hall.id,
      customerId: customer.id,
      packageId: quote.packageId,
      eventDate: input.eventDate,
      guestCount: input.guestCount,
      totalCents: quote.totalCents,
      status: 'pending',
      source: 'dashboard',
      notes: input.notes ?? '',
    },
  });

  await scope.auditLog.create({
    data: {
      actorUserId: input.actorUserId,
      action: 'booking.created',
      entity: 'booking',
      entityId: booking.id,
      meta: JSON.stringify({ hallId: hall.id, source: 'dashboard' }),
    },
  });

  return { booking, quote };
}
