/* eslint-disable no-console */
import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcryptjs';
import path from 'node:path';

/**
 * Demo data. Runs with the raw Prisma client on purpose: a seed has no tenant
 * context and is not part of the request path.
 */

const url = process.env.DATABASE_URL ?? 'file:./dev.db';
const resolved = url.startsWith('file:') && !path.isAbsolute(url.slice(5))
  ? `file:${path.resolve(process.cwd(), 'prisma', url.slice(5).replace(/^\.\//, ''))}`
  : url;

const prisma = new PrismaClient({ datasources: { db: { url: resolved } } });

const PASSWORD = 'Password123!';
const day = 24 * 60 * 60 * 1000;
const at = (days: number) => new Date(Date.now() + days * day);

async function reset() {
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

async function main() {
  console.log('Seeding demo data…');
  await reset();
  const passwordHash = await bcrypt.hash(PASSWORD, 10);

  /* ---------------------------------------------------------------- plans */
  const planData = [
    {
      code: 'free_trial',
      nameAr: 'التجربة المجانية',
      name: 'Free trial',
      monthlyPriceCents: 0,
      annualPriceCents: 0,
      trialDays: 14,
      features: ['public_listing', 'online_booking'],
      maxHalls: 1,
      maxEmployees: 1,
      sortOrder: 1,
    },
    {
      code: 'basic',
      nameAr: 'الأساسية',
      name: 'Basic',
      monthlyPriceCents: 99000,
      annualPriceCents: 990000,
      trialDays: 14,
      features: ['public_listing', 'online_booking', 'staff_accounts'],
      maxHalls: 1,
      maxEmployees: 2,
      sortOrder: 2,
    },
    {
      code: 'professional',
      nameAr: 'الاحترافية',
      name: 'Professional',
      monthlyPriceCents: 249000,
      annualPriceCents: 2490000,
      trialDays: 14,
      features: [
        'public_listing',
        'online_booking',
        'offers',
        'analytics',
        'custom_branding',
        'multi_hall',
        'staff_accounts',
      ],
      maxHalls: 5,
      maxEmployees: 10,
      sortOrder: 3,
    },
    {
      code: 'enterprise',
      nameAr: 'المؤسسية',
      name: 'Enterprise',
      monthlyPriceCents: 599000,
      annualPriceCents: 5990000,
      trialDays: 14,
      features: [
        'public_listing',
        'online_booking',
        'offers',
        'analytics',
        'custom_branding',
        'multi_hall',
        'staff_accounts',
        'api_access',
        'priority_support',
      ],
      maxHalls: 50,
      maxEmployees: 100,
      sortOrder: 4,
    },
  ];

  const plans: Record<string, string> = {};
  for (const plan of planData) {
    const created = await prisma.plan.create({
      data: { ...plan, features: JSON.stringify(plan.features) },
    });
    plans[plan.code] = created.id;
  }

  /* ---------------------------------------------------------------- users */
  const admin = await prisma.user.create({
    data: { email: 'admin@demo.test', name: 'Platform Admin', passwordHash, isPlatformAdmin: true },
  });
  const owner1 = await prisma.user.create({
    data: { email: 'owner@nilegrand.test', name: 'Mona Adel', passwordHash, phone: '+201000000001' },
  });
  const manager = await prisma.user.create({
    data: { email: 'manager@demo.test', name: 'Hassan Fathy', passwordHash, phone: '+201000000002' },
  });
  const staff = await prisma.user.create({
    data: { email: 'staff@demo.test', name: 'Nour Samir', passwordHash, phone: '+201000000003' },
  });
  const owner2 = await prisma.user.create({
    data: { email: 'owner@royalgardens.test', name: 'Karim Zaki', passwordHash },
  });
  const owner3 = await prisma.user.create({
    data: { email: 'owner@deltahouse.test', name: 'Salma Hosny', passwordHash },
  });
  const customer = await prisma.user.create({
    data: { email: 'customer@demo.test', name: 'Yara Mahmoud', passwordHash, phone: '+201000000010' },
  });

  /* -------------------------------------------------------------- tenants */
  const nile = await prisma.tenant.create({
    data: {
      name: 'Nile Grand Halls',
      nameAr: 'قاعات النيل الكبرى',
      slug: 'nile-grand-halls',
      status: 'approved',
      contactEmail: 'owner@nilegrand.test',
      contactPhone: '+201000000001',
      city: 'Cairo',
      cityAr: 'القاهرة',
      approvedAt: at(-60),
      commissionRate: 0.07,
      branding: JSON.stringify({ primaryColor: '#7c3aed', logoUrl: null, tagline: 'Riverside weddings since 1998' }),
      settings: JSON.stringify({ currency: 'EGP', locale: 'en', timezone: 'Africa/Cairo', cancellationPolicy: 'Free cancellation up to 30 days before the event.' }),
      memberships: {
        create: [
          { userId: owner1.id, role: 'tenant_owner' },
          { userId: manager.id, role: 'tenant_manager' },
          { userId: staff.id, role: 'tenant_staff' },
        ],
      },
      subscriptions: {
        create: {
          planId: plans.professional,
          period: 'monthly',
          status: 'active',
          currentPeriodStart: at(-10),
          currentPeriodEnd: at(20),
        },
      },
    },
  });

  const royal = await prisma.tenant.create({
    data: {
      name: 'Royal Gardens Events',
      nameAr: 'حدائق رويال للمناسبات',
      slug: 'royal-gardens-events',
      status: 'approved',
      contactEmail: 'owner@royalgardens.test',
      city: 'Giza',
      cityAr: 'الجيزة',
      approvedAt: at(-30),
      commissionRate: 0.05,
      memberships: {
        create: [
          { userId: owner2.id, role: 'tenant_owner' },
          { userId: manager.id, role: 'tenant_staff' },
        ],
      },
      subscriptions: {
        create: {
          planId: plans.basic,
          period: 'monthly',
          status: 'active',
          currentPeriodStart: at(-5),
          currentPeriodEnd: at(25),
        },
      },
    },
  });

  const delta = await prisma.tenant.create({
    data: {
      name: 'Delta Celebration House',
      nameAr: 'بيت الاحتفالات بالدلتا',
      slug: 'delta-celebration-house',
      status: 'approved',
      contactEmail: 'owner@deltahouse.test',
      city: 'Mansoura',
      cityAr: 'المنصورة',
      approvedAt: at(-90),
      commissionRate: 0.1,
      memberships: { create: [{ userId: owner3.id, role: 'tenant_owner' }] },
      subscriptions: {
        create: {
          planId: plans.enterprise,
          period: 'annual',
          status: 'active',
          currentPeriodStart: at(-40),
          currentPeriodEnd: at(325),
        },
      },
    },
  });

  const sunset = await prisma.tenant.create({
    data: {
      name: 'Sunset Venues',
      nameAr: 'قاعات الغروب',
      slug: 'sunset-venues',
      status: 'pending',
      contactEmail: 'hello@sunsetvenues.test',
      city: 'Alexandria',
      cityAr: 'الإسكندرية',
      subscriptions: {
        create: {
          planId: plans.free_trial,
          period: 'monthly',
          status: 'trialing',
          currentPeriodStart: at(-2),
          currentPeriodEnd: at(12),
          trialEndsAt: at(12),
        },
      },
    },
  });

  const oldPalace = await prisma.tenant.create({
    data: {
      name: 'Old Palace Weddings',
      nameAr: 'أفراح القصر القديم',
      slug: 'old-palace-weddings',
      status: 'suspended',
      contactEmail: 'hello@oldpalace.test',
      city: 'Cairo',
      cityAr: 'القاهرة',
      approvedAt: at(-200),
      subscriptions: {
        create: {
          planId: plans.professional,
          period: 'monthly',
          status: 'active',
          currentPeriodStart: at(-3),
          currentPeriodEnd: at(27),
        },
      },
    },
  });

  const alexSea = await prisma.tenant.create({
    data: {
      name: 'Alexandria Sea Halls',
      nameAr: 'قاعات البحر بالإسكندرية',
      slug: 'alexandria-sea-halls',
      status: 'approved',
      contactEmail: 'hello@seahalls.test',
      city: 'Alexandria',
      cityAr: 'الإسكندرية',
      approvedAt: at(-120),
      subscriptions: {
        create: {
          planId: plans.professional,
          period: 'monthly',
          status: 'active',
          currentPeriodStart: at(-45),
          currentPeriodEnd: at(-15), // lapsed: public listing must disappear
        },
      },
    },
  });

  /* ---------------------------------------------------------------- halls */
  const nileHall1 = await prisma.hall.create({
    data: {
      tenantId: nile.id,
      name: 'Nile Terrace',
      nameAr: 'تراس النيل',
      descriptionAr: 'تراس مفتوح على النيل مع سرادق زجاجي.',
      addressAr: '٢٦ كورنيش النيل',
      slug: 'nile-terrace',
      description: 'Open-air terrace on the Nile with a glass marquee.',
      city: 'Cairo',
      cityAr: 'القاهرة',
      address: '26 Corniche El Nil',
      capacity: 400,
      basePriceCents: 4500000,
      status: 'published',
      amenities: JSON.stringify(['Nile view', 'Outdoor terrace', 'Valet parking', 'Bridal suite']),
      amenitiesAr: JSON.stringify(['إطلالة على النيل','تراس خارجي','باركنج مع خدمة صف السيارات','غرفة للعروس']),
    },
  });
  const nileHall2 = await prisma.hall.create({
    data: {
      tenantId: nile.id,
      name: 'Grand Ballroom',
      nameAr: 'القاعة الكبرى',
      descriptionAr: 'قاعة داخلية للأفراح الكبيرة.',
      slug: 'grand-ballroom',
      description: 'Indoor ballroom for large weddings.',
      city: 'Cairo',
      cityAr: 'القاهرة',
      capacity: 800,
      basePriceCents: 6500000,
      status: 'published',
      amenities: JSON.stringify(['Air conditioned', 'Stage', 'Valet parking']),
      amenitiesAr: JSON.stringify(['تكييف مركزي','مسرح','باركنج مع خدمة صف السيارات']),
    },
  });
  const royalHall = await prisma.hall.create({
    data: {
      tenantId: royal.id,
      name: 'Royal Garden',
      nameAr: 'الحديقة الملكية',
      descriptionAr: 'حديقة بنافورة وعرش نباتي.',
      slug: 'royal-garden',
      description: 'Garden venue with fountain and pergola.',
      city: 'Giza',
      cityAr: 'الجيزة',
      capacity: 250,
      basePriceCents: 2800000,
      status: 'published',
      amenities: JSON.stringify(['Garden', 'Fountain', 'Parking']),
      amenitiesAr: JSON.stringify(['حديقة','نافورة','باركنج']),
    },
  });
  const deltaHall1 = await prisma.hall.create({
    data: {
      tenantId: delta.id,
      name: 'Delta Nile Hall',
      nameAr: 'قاعة دلتا النيل',
      slug: 'delta-nile-hall',
      city: 'Mansoura',
      cityAr: 'المنصورة',
      capacity: 500,
      basePriceCents: 3200000,
      status: 'published',
      amenities: JSON.stringify(['Nile view', 'Air conditioned']),
      amenitiesAr: JSON.stringify(['إطلالة على النيل','تكييف']),
    },
  });
  const deltaHall2 = await prisma.hall.create({
    data: {
      tenantId: delta.id,
      name: 'Delta Garden',
      nameAr: 'حديقة دلتا',
      slug: 'delta-garden',
      city: 'Mansoura',
      cityAr: 'المنصورة',
      capacity: 300,
      basePriceCents: 1900000,
      status: 'draft',
      amenities: JSON.stringify(['Garden']),
      amenitiesAr: JSON.stringify(['حديقة']),
    },
  });
  await prisma.hall.create({
    data: {
      tenantId: sunset.id,
      name: 'Sunset Roof',
      nameAr: 'سطح الغروب',
      slug: 'sunset-roof',
      city: 'Alexandria',
      cityAr: 'الإسكندرية',
      capacity: 180,
      basePriceCents: 1500000,
      status: 'draft',
      amenities: JSON.stringify(['Sea view']),
      amenitiesAr: JSON.stringify(['إطلالة على البحر']),
    },
  });
  const oldPalaceHall = await prisma.hall.create({
    data: {
      tenantId: oldPalace.id,
      name: 'Old Palace Ballroom',
      nameAr: 'قاعة القصر القديم',
      slug: 'old-palace-ballroom',
      city: 'Cairo',
      cityAr: 'القاهرة',
      capacity: 600,
      basePriceCents: 5200000,
      status: 'published',
      amenities: JSON.stringify(['Historic building']),
      amenitiesAr: JSON.stringify(['مبنى تاريخي']),
    },
  });
  const seaHall = await prisma.hall.create({
    data: {
      tenantId: alexSea.id,
      name: 'Sea Breeze Hall',
      nameAr: 'قاعة نسيم البحر',
      slug: 'sea-breeze-hall',
      city: 'Alexandria',
      cityAr: 'الإسكندرية',
      capacity: 350,
      basePriceCents: 3000000,
      status: 'published',
      amenities: JSON.stringify(['Sea view']),
      amenitiesAr: JSON.stringify(['إطلالة على البحر']),
    },
  });

  /* ----------------------------------------------------- packages/services */
  await prisma.package.createMany({
    data: [
      {
        tenantId: nile.id,
        hallId: nileHall1.id,
        name: 'Golden package',
        nameAr: 'الباقة الذهبية',
        descriptionAr: 'عشاء وديكور ودي جي.',
        description: 'Dinner, decoration and DJ.',
        priceCents: 5200000,
        guestCapacity: 400,
        inclusions: JSON.stringify(['Dinner buffet', 'Decoration', 'DJ', 'Photographer 4h']),
        inclusionsAr: JSON.stringify(['عشاء بوفيه','ديكور','دي جي','مصور ٤ ساعات']),
      },
      {
        tenantId: nile.id,
        hallId: nileHall1.id,
        name: 'Platinum package',
        nameAr: 'الباقة البلاتينية',
        descriptionAr: 'كل ما في الذهبية مع فرقة موسيقية.',
        description: 'Everything in Golden plus live band.',
        priceCents: 7200000,
        guestCapacity: 400,
        inclusions: JSON.stringify(['Dinner buffet', 'Premium decoration', 'Live band', 'Photographer 8h']),
        inclusionsAr: JSON.stringify(['عشاء بوفيه','ديكور فاخر','فرقة موسيقية','مصور ٨ ساعات']),
      },
      {
        tenantId: nile.id,
        hallId: nileHall2.id,
        name: 'Ballroom classic',
        nameAr: 'الباقة الكلاسيكية',
        descriptionAr: 'استقبال داخلي مع ضيافة.',
        description: 'Indoor reception with catering.',
        priceCents: 7000000,
        guestCapacity: 800,
        inclusions: JSON.stringify(['Catering', 'Stage design', 'Lighting']),
        inclusionsAr: JSON.stringify(['ضيافة','تصميم مسرح','إضاءة']),
      },
      {
        tenantId: royal.id,
        hallId: royalHall.id,
        name: 'Garden day',
        nameAr: 'يوم الحديقة',
        descriptionAr: 'فرح نهاري في الحديقة.',
        description: 'Daytime garden wedding.',
        priceCents: 3100000,
        guestCapacity: 250,
        inclusions: JSON.stringify(['Garden setup', 'Buffet', 'Parking']),
        inclusionsAr: JSON.stringify(['تجهيز الحديقة','بوفيه','باركنج']),
      },
      {
        tenantId: delta.id,
        hallId: deltaHall1.id,
        name: 'Delta signature',
        nameAr: 'باقة دلتا المميزة',
        descriptionAr: 'خدمة كاملة للفرح.',
        description: 'Full-service wedding.',
        priceCents: 3600000,
        guestCapacity: 500,
        inclusions: JSON.stringify(['Catering', 'Decoration', 'Photo']),
        inclusionsAr: JSON.stringify(['ضيافة','ديكور','تصوير']),
      },
    ],
  });

  await prisma.service.createMany({
    data: [
      { tenantId: nile.id, hallId: nileHall1.id, name: 'Extra hour', nameAr: 'ساعة إضافية', priceCents: 250000, unit: 'per_hour' },
      { tenantId: nile.id, hallId: null, name: 'Fireworks show', nameAr: 'عرض ألعاب نارية', priceCents: 900000, unit: 'per_event' },
      { tenantId: nile.id, hallId: nileHall1.id, name: 'Welcome drinks', nameAr: 'مشروبات ترحيبية', priceCents: 15000, unit: 'per_guest' },
      { tenantId: royal.id, hallId: royalHall.id, name: 'Floral arch', nameAr: 'قوس زهور', priceCents: 350000, unit: 'per_event' },
      { tenantId: delta.id, hallId: deltaHall1.id, name: 'Bridal car', nameAr: 'سيارة العروس', priceCents: 200000, unit: 'per_event' },
    ],
  });

  await prisma.offer.create({
    data: {
      tenantId: nile.id,
      hallId: nileHall1.id,
      title: 'Early summer discount',
      titleAr: 'خصم بداية الصيف',
      description: '10% off June events.',
      descriptionAr: 'خصم ١٠٪ على مناسبات يونيو.',
      discountPercent: 10,
      startsAt: at(-5),
      endsAt: at(60),
      active: true,
    },
  });
  await prisma.offer.create({
    data: {
      tenantId: delta.id,
      hallId: null,
      title: 'Weekday offer',
      titleAr: 'عرض أيام الأسبوع',
      description: '15% off Sunday to Wednesday events.',
      descriptionAr: 'خصم ١٥٪ على مناسبات الأحد إلى الأربعاء.',
      discountPercent: 15,
      startsAt: at(-10),
      endsAt: at(40),
      active: true,
    },
  });

  /* ------------------------------------------------------------ customers */
  const nileCustomer = await prisma.customer.create({
    data: {
      tenantId: nile.id,
      userId: customer.id,
      name: 'Yara Mahmoud',
      email: 'customer@demo.test',
      phone: '+201000000010',
      notes: 'Prefers evening events.',
    },
  });
  const deltaCustomer = await prisma.customer.create({
    data: {
      tenantId: delta.id,
      userId: customer.id,
      name: 'Yara Mahmoud',
      email: 'customer@demo.test',
      phone: '+201000000010',
      notes: 'Booked the Delta signature package.',
    },
  });
  await prisma.customer.create({
    data: { tenantId: nile.id, name: 'Ahmed Sobhy', email: 'ahmed.sobhy@example.com', phone: '+201000000021' },
  });
  await prisma.customer.create({
    data: { tenantId: royal.id, name: 'Dina Farouk', email: 'dina.farouk@example.com' },
  });

  /* ------------------------------------------------------------- bookings */
  await prisma.booking.createMany({
    data: [
      {
        tenantId: nile.id,
        hallId: nileHall1.id,
        customerId: nileCustomer.id,
        userId: customer.id,
        eventDate: at(45),
        guestCount: 320,
        totalCents: 4680000,
        status: 'confirmed',
        source: 'public',
        notes: 'Saturday evening.',
      },
      {
        tenantId: nile.id,
        hallId: nileHall2.id,
        customerId: nileCustomer.id,
        userId: customer.id,
        eventDate: at(120),
        guestCount: 600,
        totalCents: 7000000,
        status: 'pending',
        source: 'dashboard',
      },
      {
        tenantId: royal.id,
        hallId: royalHall.id,
        customerId: (await prisma.customer.findFirstOrThrow({ where: { tenantId: royal.id } })).id,
        eventDate: at(30),
        guestCount: 200,
        totalCents: 3100000,
        status: 'confirmed',
        source: 'public',
      },
      {
        tenantId: delta.id,
        hallId: deltaHall1.id,
        customerId: deltaCustomer.id,
        userId: customer.id,
        eventDate: at(75),
        guestCount: 420,
        totalCents: 3060000,
        status: 'confirmed',
        source: 'public',
      },
      {
        tenantId: delta.id,
        hallId: deltaHall1.id,
        customerId: deltaCustomer.id,
        eventDate: at(-20),
        guestCount: 380,
        totalCents: 3200000,
        status: 'completed',
        source: 'dashboard',
      },
      {
        tenantId: oldPalace.id,
        hallId: oldPalaceHall.id,
        customerId: (
          await prisma.customer.create({
            data: { tenantId: oldPalace.id, name: 'Hany Rizk', email: 'hany@example.com' },
          })
        ).id,
        eventDate: at(60),
        guestCount: 500,
        totalCents: 5200000,
        status: 'pending',
        source: 'public',
      },
      {
        tenantId: alexSea.id,
        hallId: seaHall.id,
        customerId: (
          await prisma.customer.create({
            data: { tenantId: alexSea.id, name: 'Laila Nabil', email: 'laila@example.com' },
          })
        ).id,
        eventDate: at(40),
        guestCount: 300,
        totalCents: 3000000,
        status: 'cancelled',
        source: 'public',
      },
    ],
  });

  await prisma.employeeInvite.create({
    data: {
      tenantId: nile.id,
      email: 'newhire@nilegrand.test',
      role: 'tenant_staff',
      token: 'demo-invite-token-nile-001',
      invitedByUserId: owner1.id,
      expiresAt: at(7),
    },
  });

  await prisma.auditLog.create({
    data: {
      tenantId: nile.id,
      actorUserId: admin.id,
      action: 'tenant.approved',
      entity: 'tenant',
      entityId: nile.id,
      meta: JSON.stringify({ by: 'seed' }),
    },
  });

  /* --------------------------------------------------------------- report */
  const counts = {
    tenants: await prisma.tenant.count(),
    halls: await prisma.hall.count(),
    packages: await prisma.package.count(),
    services: await prisma.service.count(),
    bookings: await prisma.booking.count(),
    users: await prisma.user.count(),
  };

  console.log('\nSeed complete:', counts);
  console.log('\nDemo logins (password for every account: ' + PASSWORD + ')');
  console.log('──────────────────────────────────────────────────────────────');
  console.log('super_admin      admin@demo.test        /admin');
  console.log('tenant_owner     owner@nilegrand.test   /dashboard?tenant=' + nile.id);
  console.log('tenant_manager   manager@demo.test      /dashboard?tenant=' + nile.id + ' (manager at Nile Grand, staff at Royal Gardens)');
  console.log('tenant_staff     staff@demo.test        /dashboard?tenant=' + nile.id);
  console.log('tenant_owner     owner@royalgardens.test /dashboard?tenant=' + royal.id);
  console.log('tenant_owner     owner@deltahouse.test  /dashboard?tenant=' + delta.id);
  console.log('customer         customer@demo.test     /account (booked at Nile Grand and Delta)');
  console.log('──────────────────────────────────────────────────────────────');
  console.log('Tenant ids:');
  console.log('  Nile Grand Halls        ' + nile.id + '  (approved, professional, live)');
  console.log('  Royal Gardens Events    ' + royal.id + '  (approved, basic, live)');
  console.log('  Delta Celebration House ' + delta.id + '  (approved, enterprise, live)');
  console.log('  Sunset Venues           ' + sunset.id + '  (pending, trial)');
  console.log('  Old Palace Weddings     ' + oldPalace.id + '  (suspended, live plan)');
  console.log('  Alexandria Sea Halls    ' + alexSea.id + '  (approved, EXPIRED plan - hidden publicly)');
  console.log('  Nile Terrace hall id    ' + nileHall1.id);
  console.log('  Sea Breeze hall id      ' + seaHall.id);
  console.log('  Pending invite token    demo-invite-token-nile-001  -> /invite/demo-invite-token-nile-001');
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
