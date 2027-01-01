import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wedding_halls_app/core/api_exception.dart';
import 'package:wedding_halls_app/data/models/admin.dart';
import 'package:wedding_halls_app/data/models/catalogue.dart';
import 'package:wedding_halls_app/data/repositories/admin_repository.dart';
import 'package:wedding_halls_app/data/repositories/booking_repository.dart';
import 'package:wedding_halls_app/data/repositories/catalogue_repository.dart';
import 'package:wedding_halls_app/data/repositories/tenant_repository.dart';
import 'package:wedding_halls_app/presentation/blocs/catalogue_cubit.dart';
import 'package:wedding_halls_app/presentation/blocs/tenant_cubit.dart';
import 'package:wedding_halls_app/presentation/screens/admin_screen.dart';
import 'package:wedding_halls_app/presentation/screens/catalogue_screen.dart';
import 'package:wedding_halls_app/presentation/screens/hall_detail_screen.dart';
import 'package:wedding_halls_app/presentation/screens/my_bookings_screen.dart';
import 'package:wedding_halls_app/presentation/screens/tenant_overview_screen.dart';
import 'package:wedding_halls_app/presentation/widgets/hall_visual.dart';

import 'helpers.dart';

class MockCatalogueRepository extends Mock implements CatalogueRepository {}

class MockBookingRepository extends Mock implements BookingRepository {}

class MockTenantRepository extends Mock implements TenantRepository {}

class MockAdminRepository extends Mock implements AdminRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(const CatalogueFilter());
  });

  group('CatalogueScreen', () {
    late MockCatalogueRepository catalogue;
    late MockBookingRepository bookings;

    setUp(() {
      catalogue = MockCatalogueRepository();
      bookings = MockBookingRepository();
    });

    Widget screen() => BlocProvider<CatalogueCubit>(
          create: (_) => CatalogueCubit(repository: catalogue)..load(),
          child: CatalogueScreen(catalogue: catalogue, bookings: bookings),
        );

    testWidgets('shows the halls in English', (tester) async {
      when(() => catalogue.search(any(), page: any(named: 'page'), pageSize: any(named: 'pageSize')))
          .thenAnswer((_) async => HallPage(items: [sampleHall()], total: 1, page: 1, pageSize: 12));

      await pumpApp(tester, screen());
      await tester.pumpAndSettle();

      expect(find.text('Grand Ballroom'), findsOneWidget);
      expect(find.text('Nile Grand Halls'), findsOneWidget);
      expect(find.textContaining('halls available'), findsOneWidget);
    });

    testWidgets('renders a card with its photo header, price and action', (tester) async {
      when(() => catalogue.search(any(), page: any(named: 'page'), pageSize: any(named: 'pageSize')))
          .thenAnswer((_) async => HallPage(items: [sampleHall()], total: 1, page: 1, pageSize: 12));

      await pumpApp(tester, screen());
      await tester.pumpAndSettle();

      // The card is not a blank box: it carries the venue photograph, the price
      // and the action that opens it.
      expect(find.byType(HallBanner), findsOneWidget);
      expect(find.byType(Image), findsWidgets);
      expect(find.text('45,000 EGP'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'View hall'), findsOneWidget);
      expect(find.text('Air conditioned'), findsOneWidget);
    });

    testWidgets('renders Arabic content right-to-left', (tester) async {
      when(() => catalogue.search(any(), page: any(named: 'page'), pageSize: any(named: 'pageSize')))
          .thenAnswer((_) async => HallPage(items: [sampleHall()], total: 1, page: 1, pageSize: 12));

      await pumpApp(tester, screen(), locale: const Locale('ar'));
      await tester.pumpAndSettle();

      expect(find.text('القاعة الكبرى'), findsOneWidget);
      expect(find.text('Grand Ballroom'), findsNothing);
      final direction = Directionality.of(tester.element(find.byType(Scaffold).first));
      expect(direction, TextDirection.rtl);
    });

    testWidgets('shows the empty state, not a blank page', (tester) async {
      when(() => catalogue.search(any(), page: any(named: 'page'), pageSize: any(named: 'pageSize')))
          .thenAnswer((_) async => const HallPage(items: [], total: 0, page: 1, pageSize: 12));

      await pumpApp(tester, screen());
      await tester.pumpAndSettle();

      expect(find.text('No halls match these filters'), findsOneWidget);
      expect(find.textContaining('Try a wider capacity'), findsOneWidget);
    });

    testWidgets('shows the failure and a retry, not a blank page', (tester) async {
      when(() => catalogue.search(any(), page: any(named: 'page'), pageSize: any(named: 'pageSize')))
          .thenThrow(const ApiException(code: ApiException.networkCode, message: 'offline'));

      await pumpApp(tester, screen());
      await tester.pumpAndSettle();

      expect(find.text('Could not reach the server.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  group('HallDetailScreen', () {
    testWidgets('shows packages, services and the booking action', (tester) async {
      final catalogue = MockCatalogueRepository();
      final bookings = MockBookingRepository();
      when(() => catalogue.hall('hall-1')).thenAnswer((_) async => sampleHall());

      await pumpApp(tester, HallDetailScreen(hallId: 'hall-1', catalogue: catalogue, bookings: bookings));
      await tester.pumpAndSettle();

      expect(find.text('Grand Ballroom'), findsOneWidget);
      expect(find.text('Golden package'), findsOneWidget);

      // Services and the action sit below the fold on a phone-sized viewport.
      await tester.scrollUntilVisible(find.text('Extra hour'), 300);
      expect(find.text('Extra hour'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Book this hall'), 300);
      expect(find.text('Book this hall'), findsOneWidget);
    });

    testWidgets('shows Arabic copy when the language is Arabic', (tester) async {
      final catalogue = MockCatalogueRepository();
      final bookings = MockBookingRepository();
      when(() => catalogue.hall('hall-1')).thenAnswer((_) async => sampleHall());

      await pumpApp(
        tester,
        HallDetailScreen(hallId: 'hall-1', catalogue: catalogue, bookings: bookings),
        locale: const Locale('ar'),
      );
      await tester.pumpAndSettle();

      expect(find.text('القاعة الكبرى'), findsOneWidget);
      expect(find.text('الباقة الذهبية'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('احجز هذه القاعة'), 300);
      expect(find.text('احجز هذه القاعة'), findsOneWidget);
    });
  });

  group('MyBookingsScreen', () {
    testWidgets('lists bookings across businesses with their status', (tester) async {
      final bookings = MockBookingRepository();
      when(bookings.mine).thenAnswer((_) async => [sampleBooking()]);

      await pumpApp(tester, MyBookingsScreen(repository: bookings));
      await tester.pumpAndSettle();

      expect(find.text('Grand Ballroom'), findsOneWidget);
      expect(find.text('Nile Grand Halls'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
    });

    testWidgets('shows the empty state when there are none', (tester) async {
      final bookings = MockBookingRepository();
      when(bookings.mine).thenAnswer((_) async => []);

      await pumpApp(tester, MyBookingsScreen(repository: bookings));
      await tester.pumpAndSettle();

      expect(find.text('No bookings yet'), findsOneWidget);
    });
  });

  group('TenantOverviewScreen', () {
    testWidgets('shows the numbers and the plan', (tester) async {
      final tenants = MockTenantRepository();
      when(() => tenants.entitlements('tenant-1')).thenAnswer((_) async => sampleEntitlements);
      when(() => tenants.overview('tenant-1')).thenAnswer((_) async => sampleOverview);

      await pumpApp(
        tester,
        const TenantOverviewScreen(),
        providers: [
          BlocProvider<TenantCubit>(
            create: (_) => TenantCubit(repository: tenants, membership: sampleMembership())..load(),
          ),
        ],
      );
      await tester.pumpAndSettle();

      expect(find.text('Nile Grand Halls'), findsOneWidget);
      expect(find.text('Professional'), findsOneWidget);
      expect(find.text('Confirmed revenue'), findsOneWidget);
    });

    testWidgets('tells staff they are read-only', (tester) async {
      final tenants = MockTenantRepository();
      when(() => tenants.entitlements('tenant-1')).thenAnswer((_) async => sampleEntitlements);
      when(() => tenants.overview('tenant-1')).thenAnswer((_) async => sampleOverview);

      await pumpApp(
        tester,
        const TenantOverviewScreen(),
        providers: [
          BlocProvider<TenantCubit>(
            create: (_) => TenantCubit(repository: tenants, membership: sampleMembership(role: 'tenant_staff'))
              ..load(),
          ),
        ],
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('staff access'), findsOneWidget);
    });
  });

  group('AdminScreen', () {
    testWidgets('offers approve for a pending business and suspend for a live one', (tester) async {
      final admin = MockAdminRepository();
      when(admin.tenants).thenAnswer((_) async => const [
            TenantSummary(
              id: 't1',
              name: 'Sunset Venues',
              slug: 'sunset-venues',
              status: 'pending',
              city: 'Cairo',
              plan: 'free_trial',
              subscriptionStatus: 'trial',
              isLive: false,
              halls: 1,
              memberships: 1,
              bookings: 0,
            ),
            TenantSummary(
              id: 't2',
              name: 'Nile Grand Halls',
              slug: 'nile-grand-halls',
              status: 'approved',
              city: 'Cairo',
              plan: 'professional',
              subscriptionStatus: 'active',
              isLive: true,
              halls: 2,
              memberships: 3,
              bookings: 2,
            ),
          ]);
      when(admin.overview).thenAnswer((_) async => const PlatformOverview(
            tenants: 6,
            halls: 8,
            bookings: 7,
            pendingBookings: 3,
            confirmedBookings: 4,
            cancelledBookings: 0,
            gmvCents: 14040000,
            commissionCents: 1108600,
            tenantsByStatus: {'approved': 4, 'pending': 1, 'suspended': 1},
            plans: [],
          ));

      await pumpApp(tester, AdminScreen(repository: admin));
      await tester.pumpAndSettle();

      expect(find.text('Sunset Venues'), findsOneWidget);
      expect(find.text('Approve'), findsOneWidget);
      expect(find.text('Suspend'), findsOneWidget);
    });
  });
}
