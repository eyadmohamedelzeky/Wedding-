import { Router } from 'express';
import { getPublicHall, listPlans, searchPublicHalls, findUserById } from '../db/platform';
import { asyncHandler } from '../lib/async';
import { NotFoundError, UnauthorizedError } from '../lib/errors';
import { publicHallQuerySchema, bookingCreateSchema } from '../http/schemas';
import { requireAuth } from '../middleware/auth';
import { createPublicBooking } from '../services/booking';

export const publicRouter = Router();

publicRouter.get(
  '/halls',
  asyncHandler(async (req, res) => {
    const query = publicHallQuerySchema.parse(req.query);
    const result = await searchPublicHalls(query);
    res.json(result);
  }),
);

publicRouter.get(
  '/halls/:hallId',
  asyncHandler(async (req, res) => {
    const hall = await getPublicHall(req.params.hallId);
    if (!hall) throw new NotFoundError('Hall not found');
    res.json(hall);
  }),
);

publicRouter.get(
  '/plans',
  asyncHandler(async (_req, res) => {
    const plans = await listPlans();
    res.json({
      plans: plans
        .filter((p) => p.isPublic)
        .map((p) => ({
          code: p.code,
          name: p.name,
          monthlyPriceCents: p.monthlyPriceCents,
          annualPriceCents: p.annualPriceCents,
          trialDays: p.trialDays,
          features: JSON.parse(p.features) as string[],
          maxHalls: p.maxHalls,
          maxEmployees: p.maxEmployees,
        })),
    });
  }),
);

/**
 * A customer books a hall. `tenantId` comes from the hall itself - the client never
 * picks the tenant - and the booking is written through that tenant's scope.
 */
publicRouter.post(
  '/bookings',
  requireAuth,
  asyncHandler(async (req, res) => {
    const body = bookingCreateSchema.parse(req.body);
    const hall = await getPublicHall(body.hallId);
    if (!hall) throw new NotFoundError('Hall not found');

    const user = await findUserById(req.auth!.userId);
    if (!user) throw new UnauthorizedError();

    const { booking } = await createPublicBooking({
      tenantId: hall.tenant.id,
      hallId: hall.id,
      packageId: body.packageId ?? null,
      eventDate: body.eventDate,
      guestCount: body.guestCount,
      notes: body.notes,
      userId: user.id,
      customerName: body.customerName ?? user.name,
      customerEmail: body.customerEmail ?? user.email,
      customerPhone: body.customerPhone ?? user.phone,
      source: 'public',
    });

    res.status(201).json({
      booking: {
        id: booking.id,
        tenantId: booking.tenantId,
        hallId: booking.hallId,
        eventDate: booking.eventDate,
        guestCount: booking.guestCount,
        totalCents: booking.totalCents,
        status: booking.status,
        createdAt: booking.createdAt,
      },
    });
  }),
);
