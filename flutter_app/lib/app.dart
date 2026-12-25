import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/brand.dart';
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
import 'presentation/widgets/brand_intro.dart';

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
      home: _IntroGate(
        freezeAt: demo?.intro,
        child: _RootGate(
        demo: demo,
        catalogue: catalogue,
        bookings: bookings,
        tenants: tenants,
        admin: admin,
      ),
      ),
    );
  }
}

/// Plays the animated intro once on cold start, then shows the app.
///
/// Skipped entirely when the platform asks for reduced motion, and when the
/// demo build pins a frame (`?intro=0.6`) it never hands off, so a screenshot
/// run can photograph that frame.
class _IntroGate extends StatefulWidget {
  const _IntroGate({required this.child, this.freezeAt});

  final Widget child;
  final double? freezeAt;

  @override
  State<_IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<_IntroGate> {
  bool _finished = false;

  @override
  Widget build(BuildContext context) {
    if (_finished) return widget.child;
    return BrandIntro(
      freezeAt: widget.freezeAt,
      onDone: () => setState(() => _finished = true),
    );
  }
}

/// Material 3, one seed colour, Arabic and Latin both comfortable.
ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF6D28D9));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.page,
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
