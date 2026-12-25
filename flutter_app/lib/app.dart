import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/demo.dart';
import 'data/models/session.dart';
import 'data/repositories/admin_repository.dart';
import 'data/repositories/booking_repository.dart';
import 'data/repositories/catalogue_repository.dart';
import 'data/repositories/tenant_repository.dart';
import 'l10n/app_localizations.dart';
import 'presentation/blocs/auth_cubit.dart';
import 'presentation/blocs/catalogue_cubit.dart';
import 'presentation/blocs/locale_cubit.dart';
import 'presentation/screens/home_shell.dart';
import 'presentation/screens/login_screen.dart';

/// The app: locale, theme and the one decision that matters at the top level -
/// signed in or not.
class WeddingHallsApp extends StatelessWidget {
  const WeddingHallsApp({
    super.key,
    this.demo,
    required this.catalogue,
    required this.bookings,
    required this.tenants,
    required this.admin,
  });

  final DemoLaunch? demo;
  final CatalogueRepository catalogue;
  final BookingRepository bookings;
  final TenantRepository tenants;
  final AdminRepository admin;

  @override
  Widget build(BuildContext context) {
    final localeCubit = context.watch<LocaleCubit>();

    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      locale: localeCubit.state,
      supportedLocales: LocaleCubit.supported,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: buildTheme(),
      home: _RootGate(
        demo: demo,
        catalogue: catalogue,
        bookings: bookings,
        tenants: tenants,
        admin: admin,
      ),
    );
  }
}

/// Material 3, one seed colour, Arabic and Latin both comfortable.
ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF6D28D9));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF6F5FB),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );
}

class _RootGate extends StatelessWidget {
  const _RootGate({
    this.demo,
    required this.catalogue,
    required this.bookings,
    required this.tenants,
    required this.admin,
  });

  final DemoLaunch? demo;
  final CatalogueRepository catalogue;
  final BookingRepository bookings;
  final TenantRepository tenants;
  final AdminRepository admin;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        switch (state.status) {
          case AuthStatus.unknown:
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          case AuthStatus.signedOut:
            return const LoginScreen();
          case AuthStatus.signedIn:
            final session = state.session!;
            return MultiBlocProvider(
              providers: [
                BlocProvider<CatalogueCubit>(create: (_) => CatalogueCubit(repository: catalogue)),
              ],
              child: HomeShell(
                session: session,
                initialTab: demo?.tab ?? 0,
                demoScreen: demo?.screen,
                demoHallId: demo?.hallId,
                catalogue: catalogue,
                bookings: bookings,
                tenants: tenants,
                admin: admin,
              ),
            );
        }
      },
    );
  }
}

/// Kept out of [HomeShell] so tests can build a shell for a given session.
List<Membership> membershipsOf(Session session) => session.memberships;
