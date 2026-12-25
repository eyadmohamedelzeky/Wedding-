import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wedding_halls_app/data/models/booking.dart';
import 'package:wedding_halls_app/data/models/catalogue.dart';
import 'package:wedding_halls_app/data/models/session.dart';
import 'package:wedding_halls_app/l10n/app_localizations.dart';
import 'package:wedding_halls_app/presentation/blocs/locale_cubit.dart';

/// Wraps a screen with the localisations, a locale and any cubits it needs, so
/// a widget test builds the same tree the app does.
Widget wrapApp(Widget child, {Locale locale = const Locale('en'), List<BlocProvider> providers = const []}) {
  Widget tree = child;
  if (providers.isNotEmpty) {
    tree = MultiBlocProvider(providers: providers, child: child);
  }
  return MaterialApp(
    locale: locale,
    supportedLocales: LocaleCubit.supported,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    // Screens are built to sit inside the shell, so give them the Material
    // ancestor and a Scaffold the real app provides.
    home: Scaffold(body: tree),
  );
}

Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  Locale locale = const Locale('en'),
  List<BlocProvider> providers = const [],
}) async {
  await tester.pumpWidget(wrapApp(child, locale: locale, providers: providers));
  await tester.pump();
}

Hall sampleHall({
  String id = 'hall-1',
  String name = 'Grand Ballroom',
  String nameAr = 'القاعة الكبرى',
  int capacity = 400,
  int basePriceCents = 4500000,
}) =>
    Hall(
      id: id,
      name: name,
      nameAr: nameAr,
      city: 'Cairo',
      cityAr: 'القاهرة',
      capacity: capacity,
      basePriceCents: basePriceCents,
      description: 'Indoor ballroom for large weddings.',
      descriptionAr: 'قاعة داخلية للأفراح الكبيرة.',
      amenities: const ['Air conditioned'],
      amenitiesAr: const ['مكيفة'],
      business: const HallBusiness(
        id: 'tenant-1',
        name: 'Nile Grand Halls',
        nameAr: 'قاعات النيل الكبرى',
        slug: 'nile-grand-halls',
      ),
      packages: const [
        HallPackage(
          id: 'pkg-1',
          name: 'Golden package',
          nameAr: 'الباقة الذهبية',
          priceCents: 5200000,
          guestCapacity: 400,
          inclusions: ['Dinner buffet'],
          inclusionsAr: ['بوفيه عشاء'],
        ),
      ],
      services: const [
        HallService(id: 'svc-1', name: 'Extra hour', nameAr: 'ساعة إضافية', priceCents: 250000, unit: 'per_hour'),
      ],
      offers: const [],
    );

Booking sampleBooking({String id = 'booking-1', String status = 'pending'}) => Booking(
      id: id,
      tenantId: 'tenant-1',
      eventDate: DateTime(2027, 4, 24),
      guestCount: 250,
      totalCents: 5200000,
      status: status,
      createdAt: DateTime(2026, 12, 25),
      hall: const BookingHallRef(id: 'hall-1', name: 'Grand Ballroom', city: 'Cairo'),
      customer: const BookingCustomerRef(id: 'cust-1', name: 'Yara Mahmoud', email: 'customer@demo.test'),
      business: const BookingBusinessRef(id: 'tenant-1', name: 'Nile Grand Halls', slug: 'nile-grand-halls'),
    );

Membership sampleMembership({String role = 'tenant_owner', String status = 'approved'}) => Membership(
      tenantId: 'tenant-1',
      tenantName: 'Nile Grand Halls',
      tenantSlug: 'nile-grand-halls',
      tenantStatus: status,
      role: role,
      status: 'active',
      plan: 'professional',
    );

const sampleEntitlements = Entitlements(
  tenantId: 'tenant-1',
  tenantStatus: 'approved',
  planCode: 'professional',
  planName: 'Professional',
  subscriptionStatus: 'active',
  period: 'monthly',
  features: ['public_listing', 'analytics'],
  maxHalls: 2,
  maxEmployees: 10,
  isLive: true,
  isPubliclyLive: true,
);

const sampleOverview = TenantOverview(
  halls: 2,
  bookings: 7,
  customers: 3,
  gmvCents: 4680000,
  commissionCents: 327600,
  commissionRate: 0.07,
  bookingsByStatus: {'pending': 3, 'confirmed': 4},
);
