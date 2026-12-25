import { z } from 'zod';
import { BOOKING_STATUSES } from '../services/booking';
import { TENANT_ROLES } from '../rbac';

export const registerSchema = z.object({
  name: z.string().min(2).max(120),
  email: z.string().email(),
  password: z.string().min(8).max(200),
  phone: z.string().min(5).max(40).optional(),
});

export const loginSchema = z.object({
  email: z.string().email(),
  password: z.string().min(1),
});

export const hallCreateSchema = z.object({
  name: z.string().min(2).max(160),
  slug: z.string().min(2).max(60).regex(/^[a-z0-9-]+$/).optional(),
  description: z.string().max(4000).optional(),
  city: z.string().min(2).max(80),
  address: z.string().max(300).optional(),
  capacity: z.number().int().min(1).max(20000),
  basePriceCents: z.number().int().min(0),
  status: z.enum(['draft', 'published', 'hidden']).optional(),
  amenities: z.array(z.string().max(60)).max(40).optional(),
});

export const hallUpdateSchema = hallCreateSchema.partial();

export const packageSchema = z.object({
  hallId: z.string().min(1),
  name: z.string().min(2).max(160),
  description: z.string().max(2000).optional(),
  priceCents: z.number().int().min(0),
  guestCapacity: z.number().int().min(1).max(20000).nullable().optional(),
  inclusions: z.array(z.string().max(80)).max(40).optional(),
  active: z.boolean().optional(),
});

export const packageUpdateSchema = packageSchema.partial().omit({ hallId: true });

export const serviceSchema = z.object({
  hallId: z.string().min(1).nullable().optional(),
  name: z.string().min(2).max(160),
  description: z.string().max(2000).optional(),
  priceCents: z.number().int().min(0),
  unit: z.enum(['per_event', 'per_guest', 'per_hour']).optional(),
  active: z.boolean().optional(),
});

export const serviceUpdateSchema = serviceSchema.partial();

export const offerSchema = z.object({
  hallId: z.string().min(1).nullable().optional(),
  title: z.string().min(2).max(160),
  description: z.string().max(2000).optional(),
  discountPercent: z.number().int().min(0).max(90),
  startsAt: z.coerce.date(),
  endsAt: z.coerce.date(),
  active: z.boolean().optional(),
});

export const offerUpdateSchema = offerSchema.partial();

export const bookingCreateSchema = z.object({
  hallId: z.string().min(1),
  packageId: z.string().min(1).nullable().optional(),
  eventDate: z.coerce.date(),
  guestCount: z.number().int().min(1).max(20000),
  notes: z.string().max(2000).optional(),
  customerName: z.string().min(2).max(120).optional(),
  customerEmail: z.string().email().optional(),
  customerPhone: z.string().min(5).max(40).optional(),
});

export const bookingStatusSchema = z.object({
  status: z.enum(BOOKING_STATUSES),
});

export const customerSchema = z.object({
  name: z.string().min(2).max(120),
  email: z.string().email(),
  phone: z.string().min(5).max(40).nullable().optional(),
  notes: z.string().max(2000).optional(),
});

export const customerUpdateSchema = customerSchema.partial();

export const inviteSchema = z.object({
  email: z.string().email(),
  role: z.enum(TENANT_ROLES).refine((r) => r !== 'tenant_owner', {
    message: 'Use ownership transfer to create another owner',
  }),
});

export const memberUpdateSchema = z.object({
  role: z.enum(TENANT_ROLES),
  status: z.enum(['active', 'disabled']).optional(),
});

export const tenantUpdateSchema = z.object({
  name: z.string().min(2).max(160).optional(),
  contactEmail: z.string().email().optional(),
  contactPhone: z.string().min(5).max(40).nullable().optional(),
  city: z.string().min(2).max(80).nullable().optional(),
});

export const tenantSettingsSchema = z.object({
  branding: z
    .object({
      primaryColor: z.string().regex(/^#[0-9a-fA-F]{6}$/).optional(),
      logoUrl: z.string().url().nullable().optional(),
      tagline: z.string().max(160).optional(),
    })
    .optional(),
  settings: z
    .object({
      currency: z.string().min(2).max(6).optional(),
      locale: z.string().min(2).max(10).optional(),
      timezone: z.string().min(3).max(60).optional(),
      bookingLeadDays: z.number().int().min(0).max(365).optional(),
      cancellationPolicy: z.string().max(2000).optional(),
    })
    .optional(),
});

export const tenantRegisterSchema = registerSchema.extend({
  businessName: z.string().min(2).max(160),
  city: z.string().min(2).max(80).optional(),
});

export const acceptInviteSchema = z.object({
  token: z.string().min(10),
  password: z.string().min(8).max(200),
  name: z.string().min(2).max(120).optional(),
});

export const adminTenantActionSchema = z.object({
  reason: z.string().max(500).optional(),
});

export const adminCommissionSchema = z.object({
  commissionRate: z.number().min(0).max(0.5),
});

export const adminSubscriptionSchema = z.object({
  planCode: z.string().min(2).max(40),
  period: z.enum(['monthly', 'annual']).optional(),
  status: z.enum(['trialing', 'active', 'past_due', 'expired', 'canceled']).optional(),
});

export const adminPlanSchema = z.object({
  code: z.string().min(2).max(40),
  name: z.string().min(2).max(80),
  monthlyPriceCents: z.number().int().min(0),
  annualPriceCents: z.number().int().min(0),
  trialDays: z.number().int().min(0).max(90).optional(),
  features: z.array(z.string().max(40)).max(30),
  maxHalls: z.number().int().min(0).max(10000),
  maxEmployees: z.number().int().min(0).max(10000),
  isPublic: z.boolean().optional(),
  sortOrder: z.number().int().min(0).max(1000).optional(),
});

export const adminPlanUpdateSchema = adminPlanSchema.partial().omit({ code: true });

export const publicHallQuerySchema = z.object({
  city: z.string().max(80).optional(),
  minCapacity: z.coerce.number().int().min(1).max(20000).optional(),
  date: z.coerce.date().optional(),
  q: z.string().max(120).optional(),
  page: z.coerce.number().int().min(1).max(1000).optional(),
  pageSize: z.coerce.number().int().min(1).max(50).optional(),
});
