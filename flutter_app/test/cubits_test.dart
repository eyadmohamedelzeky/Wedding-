import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wedding_halls_app/core/api_exception.dart';
import 'package:wedding_halls_app/data/models/catalogue.dart';
import 'package:wedding_halls_app/data/models/session.dart';
import 'package:wedding_halls_app/data/repositories/auth_repository.dart';
import 'package:wedding_halls_app/data/repositories/catalogue_repository.dart';
import 'package:wedding_halls_app/data/repositories/tenant_repository.dart';
import 'package:wedding_halls_app/presentation/blocs/auth_cubit.dart';
import 'package:wedding_halls_app/presentation/blocs/catalogue_cubit.dart';
import 'package:wedding_halls_app/presentation/blocs/tenant_cubit.dart';
import 'package:wedding_halls_app/presentation/state/load_state.dart';

import 'helpers.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockTenantRepository extends Mock implements TenantRepository {}

class MockCatalogueRepository extends Mock implements CatalogueRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(const CatalogueFilter());
  });

  group('AuthCubit', () {
    late MockAuthRepository repository;
    late AuthCubit cubit;

    setUp(() {
      repository = MockAuthRepository();
      cubit = AuthCubit(repository: repository);
    });

    test('starts unknown, then signed out when there is no saved token', () async {
      when(() => repository.restore()).thenAnswer((_) async => null);
      expect(cubit.state.status, AuthStatus.unknown);

      await cubit.restore();

      expect(cubit.state.status, AuthStatus.signedOut);
      expect(cubit.state.session, isNull);
    });

    test('restores a saved session with its memberships', () async {
      when(() => repository.restore()).thenAnswer((_) async => Session(
            token: 'token',
            user: const User(id: 'u1', email: 'owner@test', name: 'Mona', isPlatformAdmin: false),
            memberships: [sampleMembership()],
          ));

      await cubit.restore();

      expect(cubit.state.status, AuthStatus.signedIn);
      expect(cubit.state.memberships, hasLength(1));
      expect(cubit.state.memberships.first.isOwner, isTrue);
    });

    test('signs in and keeps the session', () async {
      when(() => repository.login(email: 'owner@test', password: 'secret')).thenAnswer(
        (_) async => Session(
          token: 'token',
          user: const User(id: 'u1', email: 'owner@test', name: 'Mona', isPlatformAdmin: false),
          memberships: [sampleMembership()],
        ),
      );

      final future = cubit.signIn(email: ' owner@test ', password: 'secret');
      expect(cubit.state.submitting, isTrue);
      await future;

      expect(cubit.state.status, AuthStatus.signedIn);
      expect(cubit.state.submitting, isFalse);
    });

    test('keeps the error and stays signed out when the password is wrong', () async {
      when(() => repository.login(email: any(named: 'email'), password: any(named: 'password')))
          .thenThrow(const ApiException(code: 'INVALID_CREDENTIALS', message: 'Wrong', statusCode: 401));

      await cubit.signIn(email: 'owner@test', password: 'nope');

      expect(cubit.state.status, AuthStatus.signedOut);
      expect(cubit.state.error?.code, 'INVALID_CREDENTIALS');
    });

    test('a 401 from any request drops the session', () async {
      when(() => repository.restore()).thenAnswer((_) async => Session(
            token: 'token',
            user: const User(id: 'u1', email: 'owner@test', name: 'Mona', isPlatformAdmin: false),
            memberships: [sampleMembership()],
          ));
      await cubit.restore();
      expect(cubit.state.status, AuthStatus.signedIn);

      cubit.onUnauthenticated();

      expect(cubit.state.status, AuthStatus.signedOut);
    });
  });

  group('TenantCubit', () {
    late MockTenantRepository repository;
    late TenantCubit cubit;

    setUp(() {
      repository = MockTenantRepository();
      cubit = TenantCubit(repository: repository, membership: sampleMembership());
      when(() => repository.entitlements('tenant-1')).thenAnswer((_) async => sampleEntitlements);
      when(() => repository.overview('tenant-1')).thenAnswer((_) async => sampleOverview);
    });

    test('loads the plan, its limits and the overview', () async {
      await cubit.load();

      expect(cubit.state.entitlements.status, LoadStatus.success);
      expect(cubit.state.overview.status, LoadStatus.success);
      expect(cubit.state.overview.data?.gmvCents, 4680000);
      expect(cubit.state.has('analytics'), isTrue);
      expect(cubit.state.has('custom_branding'), isFalse);
    });

    test('surfaces a failure instead of pretending the business is empty', () async {
      when(() => repository.entitlements('tenant-1')).thenThrow(
        const ApiException(code: 'PLAN_LIMIT_REACHED', message: 'No', statusCode: 402),
      );

      await cubit.load();

      expect(cubit.state.entitlements.isFailure, isTrue);
      expect(cubit.state.entitlements.error?.isPlanLimit, isTrue);
    });

    test('staff cannot manage halls, owner can', () {
      final staffCubit = TenantCubit(repository: repository, membership: sampleMembership(role: 'tenant_staff'));
      expect(staffCubit.state.membership?.canManageHalls, isFalse);
      expect(staffCubit.state.membership?.canChangeBookingStatus, isTrue);
      expect(cubit.state.membership?.canManageHalls, isTrue);
      expect(cubit.state.membership?.canManageMembers, isTrue);
    });
  });

  group('CatalogueCubit', () {
    late MockCatalogueRepository repository;
    late CatalogueCubit cubit;

    setUp(() {
      repository = MockCatalogueRepository();
      cubit = CatalogueCubit(repository: repository);
    });

    test('loads halls and reports an empty result as empty, not as loading', () async {
      when(() => repository.search(any(), page: any(named: 'page'), pageSize: any(named: 'pageSize')))
          .thenAnswer((_) async => const HallPage(items: [], total: 0, page: 1, pageSize: 12));

      await cubit.load();

      expect(cubit.state.halls.status, LoadStatus.success);
      expect(cubit.state.halls.isEmpty, isTrue);
    });

    test('passes the filters through and resets to page 1', () async {
      when(() => repository.search(any(), page: any(named: 'page'), pageSize: any(named: 'pageSize')))
          .thenAnswer((_) async => HallPage(items: [sampleHall()], total: 1, page: 1, pageSize: 12));

      await cubit.applyFilter(const CatalogueFilter(city: 'Cairo', minCapacity: 300));

      final captured = verify(() => repository.search(
            captureAny(),
            page: captureAny(named: 'page'),
            pageSize: any(named: 'pageSize'),
          )).captured;
      expect((captured[0] as CatalogueFilter).city, 'Cairo');
      expect((captured[0] as CatalogueFilter).minCapacity, 300);
      expect(captured[1], 1);
      expect(cubit.state.halls.data?.items, hasLength(1));
    });

    test('a failure keeps the previous data and exposes the error', () async {
      when(() => repository.search(any(), page: any(named: 'page'), pageSize: any(named: 'pageSize')))
          .thenAnswer((_) async => HallPage(items: [sampleHall()], total: 1, page: 1, pageSize: 12));
      await cubit.load();

      when(() => repository.search(any(), page: any(named: 'page'), pageSize: any(named: 'pageSize')))
          .thenThrow(const ApiException(code: ApiException.networkCode, message: 'offline'));
      await cubit.load();

      expect(cubit.state.halls.isFailure, isTrue);
      expect(cubit.state.halls.data?.items, hasLength(1));
    });
  });
}
