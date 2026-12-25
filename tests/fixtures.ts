import bcrypt from 'bcryptjs';
import { prisma } from '../src/db/client';
import { signToken } from '../src/lib/tokens';

export const PASSWORD = 'Password123!';

const day = 24 * 60 * 60 * 1000;
const at = (days: number) => new Date(Date.now() + days * day);

export async function resetDatabase(): Promise<void> {
  await prisma.auditLog.deleteMany();
  await prisma.booking.deleteMany();
  await prisma.customer.deleteMany();
  await prisma.offer.deleteMany();
  await prisma.service.deleteMany();
  await prisma.package.deleteMany();
  await prisma.hall.deleteMany();
  await prisma.employeeInvite.deleteMany();
  await prisma.membership.deleteMany();
  await prisma.subscription.deleteMany();
  await prisma.tenant.deleteMany();
  await prisma.plan.deleteMany();
  await prisma.user.deleteMany();
}

export type World = Awaited<ReturnType<typeof buildWorld>>;

/**
 * A world with every state that matters:
 *  A, B  approved + live (professional)  -> publicly visible, can use paid features
 *  C     pending                          -> must not be public or bookable
 *  D     suspended                        -> must not be public or bookable
 *  E     approved but subscription lapsed -> no plan features, not public
 *  F     approved + basic plan            -> live but limited (1 hall, no offers/analytics)
 */
export async function buildWorld() {
  const passwordHash = await bcrypt.hash(PASSWORD, 4);

  const plan = (code: string, features: string[], maxHalls: number, maxEmployees: number, monthly = 100000, annual = 1000000) =>
    prisma.plan.create({
      data: {
        code,
        name: code,
        monthlyPriceCents: monthly,
        annualPriceCents: annual,
        trialDays: code === 'free_trial' ? 14 : 14,
        features: JSON.stringify(features),
        maxHalls,
        maxEmployees,
      },
    });

  const freeTrial = await plan('free_trial', ['public_listing', 'online_booking'], 1, 1, 0, 0);
  const basic = await plan('basic', ['public_listing', 'online_booking', 'staff_accounts'], 1, 2, 99000, 990000);
  const professional = await plan(
    'professional',
    ['public_listing', 'online_booking', 'offers', 'analytics', 'custom_branding', 'multi_hall', 'staff_accounts'],
    5,
    10,
    249000,
    2490000,
  );
  const enterprise = await plan('enterprise', ['public_listing', 'online_booking', 'offers', 'analytics', 'custom_branding', 'multi_hall', 'staff_accounts', 'api_access'], 50, 100, 599000, 5990000);

  const user = (email: string, name: string, isPlatformAdmin = false) =>
    prisma.user.create({ data: { email, name, passwordHash, isPlatformAdmin } });

  const admin = await user('admin@test.local', 'Platform Admin', true);
  const ownerA = await user('owner-a@test.local', 'Owner A');
  const manager = await user('manager@test.local', 'Manager');
  const staffA = await user('staff-a@test.local', 'Staff A');
  const ownerB = await user('owner-b@test.local', 'Owner B');
  const customer = await user('customer@test.local', 'Customer One');
  const ownerPending = await user('owner-pending@test.local', 'Owner Pending');
  const ownerExpired = await user('owner-expired@test.local', 'Owner Expired');

  const tenant = (
    name: string,
    slug: string,
    status: string,
    planId: string,
    subStatus: string,
    periodEndDays: number,
    members: { userId: string; role: string }[],
  ) =>
    prisma.tenant.create({
      data: {
        name,
        slug,
        status,
        contactEmail: `${slug}@test.local`,
        city: slug === 'beta-venues' ? 'Alexandria' : 'Cairo',
        commissionRate: slug === 'beta-venues' ? 0.1 : 0.05,
        memberships: { create: members },
        subscriptions: {
          create: {
            planId,
            period: 'monthly',
            status: subStatus,
            currentPeriodStart: at(-20),
            currentPeriodEnd: at(periodEndDays),
          },
        },
      },
    });

  const tenantA = await tenant('Alpha Halls', 'alpha-halls', 'approved', professional.id, 'active', 20, [
    { userId: ownerA.id, role: 'tenant_owner' },
    { userId: manager.id, role: 'tenant_manager' },
    { userId: staffA.id, role: 'tenant_staff' },
  ]);
  const tenantB = await tenant('Beta Venues', 'beta-venues', 'approved', professional.id, 'active', 20, [
    { userId: ownerB.id, role: 'tenant_owner' },
    { userId: manager.id, role: 'tenant_staff' },
  ]);
  const tenantPending = await tenant('Pending Place', 'pending-place', 'pending', freeTrial.id, 'trialing', 12, [
    { userId: ownerPending.id, role: 'tenant_owner' },
  ]);
  const tenantSuspended = await tenant('Suspended Place', 'suspended-place', 'suspended', professional.id, 'active', 20, []);
  const tenantExpired = await tenant('Expired Place', 'expired-place', 'approved', professional.id, 'active', -10, [
    { userId: ownerExpired.id, role: 'tenant_owner' },
  ]);
  const tenantBasic = await tenant('Basic Place', 'basic-place', 'approved', basic.id, 'active', 20, [
    { userId: ownerB.id, role: 'tenant_owner' },
  ]);

  const hall = (tenantId: string, name: string, slug: string, status: string, capacity: number, price: number, city = 'Cairo') =>
    prisma.hall.create({
      data: { tenantId, name, slug, status, capacity, basePriceCents: price, city, amenities: JSON.stringify(['parking']) },
    });

  const aHall1 = await hall(tenantA.id, 'Alpha Main Hall', 'alpha-main', 'published', 300, 1000000);
  await prisma.hall.update({
    where: { id: aHall1.id },
    data: { nameAr: 'قاعة ألفا الرئيسية', cityAr: 'القاهرة', descriptionAr: 'قاعة كبيرة للاختبار.' },
  });
  await prisma.tenant.update({
    where: { id: tenantA.id },
    data: { nameAr: 'قاعات ألفا', cityAr: 'القاهرة' },
  });
  const aHall2 = await hall(tenantA.id, 'Alpha Small Hall', 'alpha-small', 'draft', 100, 500000);
  const bHall1 = await hall(tenantB.id, 'Beta Grand Hall', 'beta-grand', 'published', 500, 2000000, 'Alexandria');
  const pendingHall = await hall(tenantPending.id, 'Pending Hall', 'pending-hall', 'published', 200, 800000);
  const suspendedHall = await hall(tenantSuspended.id, 'Suspended Hall', 'suspended-hall', 'published', 200, 800000);
  const expiredHall = await hall(tenantExpired.id, 'Expired Hall', 'expired-hall', 'published', 200, 800000);
  const basicHall = await hall(tenantBasic.id, 'Basic Hall', 'basic-hall', 'published', 200, 800000);

  const aPackage = await prisma.package.create({
    data: {
      tenantId: tenantA.id,
      hallId: aHall1.id,
      name: 'Alpha Gold',
      nameAr: 'ألفا الذهبية',
      priceCents: 1200000,
      inclusions: JSON.stringify(['dinner']),
      inclusionsAr: JSON.stringify(['عشاء']),
    },
  });
  const bPackage = await prisma.package.create({
    data: { tenantId: tenantB.id, hallId: bHall1.id, name: 'Beta Gold', priceCents: 2200000 },
  });

  const aService = await prisma.service.create({
    data: { tenantId: tenantA.id, hallId: aHall1.id, name: 'Alpha fireworks', priceCents: 100000 },
  });
  const bService = await prisma.service.create({
    data: { tenantId: tenantB.id, hallId: bHall1.id, name: 'Beta fireworks', priceCents: 100000 },
  });

  const aOffer = await prisma.offer.create({
    data: {
      tenantId: tenantA.id,
      hallId: aHall1.id,
      title: 'Alpha spring offer',
      discountPercent: 10,
      startsAt: at(-5),
      endsAt: at(60),
    },
  });
  const bOffer = await prisma.offer.create({
    data: {
      tenantId: tenantB.id,
      hallId: bHall1.id,
      title: 'Beta offer',
      discountPercent: 20,
      startsAt: at(-5),
      endsAt: at(60),
    },
  });

  const aCustomer = await prisma.customer.create({
    data: { tenantId: tenantA.id, userId: customer.id, name: 'Customer One', email: 'customer@test.local', phone: '+201000000000' },
  });
  const bCustomer = await prisma.customer.create({
    data: { tenantId: tenantB.id, userId: customer.id, name: 'Customer One', email: 'customer@test.local' },
  });

  const aBooking = await prisma.booking.create({
    data: {
      tenantId: tenantA.id,
      hallId: aHall1.id,
      customerId: aCustomer.id,
      userId: customer.id,
      eventDate: at(200),
      guestCount: 200,
      totalCents: 1000000,
      status: 'confirmed',
    },
  });
  const bBooking = await prisma.booking.create({
    data: {
      tenantId: tenantB.id,
      hallId: bHall1.id,
      customerId: bCustomer.id,
      userId: customer.id,
      eventDate: at(201),
      guestCount: 200,
      totalCents: 2000000,
      status: 'confirmed',
    },
  });

  const aInvite = await prisma.employeeInvite.create({
    data: {
      tenantId: tenantA.id,
      email: 'invited@test.local',
      role: 'tenant_staff',
      token: 'test-invite-token-alpha',
      invitedByUserId: ownerA.id,
      expiresAt: at(7),
    },
  });

  return {
    invite: aInvite,
    plans: { freeTrial, basic, professional, enterprise },
    users: { admin, ownerA, manager, staffA, ownerB, customer, ownerPending, ownerExpired },
    tenants: { a: tenantA, b: tenantB, pending: tenantPending, suspended: tenantSuspended, expired: tenantExpired, basic: tenantBasic },
    halls: { aHall1, aHall2, bHall1, pendingHall, suspendedHall, expiredHall, basicHall },
    packages: { aPackage, bPackage },
    services: { aService, bService },
    offers: { aOffer, bOffer },
    customers: { aCustomer, bCustomer },
    bookings: { aBooking, bBooking },
    tokens: {
      admin: signToken({ sub: admin.id, admin: true }),
      ownerA: signToken({ sub: ownerA.id, admin: false }),
      manager: signToken({ sub: manager.id, admin: false }),
      staffA: signToken({ sub: staffA.id, admin: false }),
      ownerB: signToken({ sub: ownerB.id, admin: false }),
      ownerPending: signToken({ sub: ownerPending.id, admin: false }),
      ownerExpired: signToken({ sub: ownerExpired.id, admin: false }),
      customer: signToken({ sub: customer.id, admin: false }),
    },
  };
}
