import { Router } from 'express';
import { bookingsForUser } from '../db/platform';
import { asyncHandler } from '../lib/async';
import { requireAuth } from '../middleware/auth';

/**
 * The signed-in person's own records, across every business they have dealt with.
 * This is the only cross-tenant read a plain customer has, and it is filtered by
 * the authenticated user id, never by anything the caller sends.
 */
export const meRouter = Router();

meRouter.get(
  '/bookings',
  requireAuth,
  asyncHandler(async (req, res) => {
    const bookings = await bookingsForUser(req.auth!.userId);
    res.json({
      bookings: bookings.map((booking) => ({
        id: booking.id,
        tenantId: booking.tenantId,
        tenant: booking.tenant,
        hall: booking.hall,
        package: booking.package,
        eventDate: booking.eventDate,
        guestCount: booking.guestCount,
        totalCents: booking.totalCents,
        status: booking.status,
        source: booking.source,
        notes: booking.notes,
        createdAt: booking.createdAt,
      })),
    });
  }),
);
