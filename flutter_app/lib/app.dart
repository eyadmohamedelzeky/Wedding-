import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/design.dart';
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

/// Material 3 with the product's own tokens: ink text, white surfaces on a
/// neutral page, hairline borders instead of shadows, violet only where it
/// carries meaning. Arabic and Latin both sit on the same scale.
ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Tone.accent,
    brightness: Brightness.dark,
    primary: Tone.accent,
    onPrimary: Tone.onAccent,
    secondary: Tone.accent,
    onSecondary: Tone.onAccent,
    surface: Tone.surface,
    onSurface: Tone.ink,
    error: Tone.danger,
  );
  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(Tone.radiusControl),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    textTheme: TypeScale.text,
    scaffoldBackgroundColor: Tone.page,
    dividerTheme: const DividerThemeData(color: Tone.line, thickness: 1, space: 1),
    appBarTheme: const AppBarTheme(
      backgroundColor: Tone.page,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: Tone.ink,
      ),
      iconTheme: IconThemeData(color: Tone.ink),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Tone.surface,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Tone.radiusCard),
        side: const BorderSide(color: Tone.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Tone.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      labelStyle: const TextStyle(color: Tone.muted, fontSize: 14),
      hintStyle: const TextStyle(color: Tone.faint, fontSize: 14),
      border: border(Tone.line),
      enabledBorder: border(Tone.line),
      focusedBorder: border(Tone.ink, 1.6),
      errorBorder: border(Tone.danger),
      focusedErrorBorder: border(Tone.danger, 1.6),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Tone.accent,
        foregroundColor: Tone.onAccent,
        disabledBackgroundColor: Tone.line,
        disabledForegroundColor: Tone.faint,
        minimumSize: const Size(0, 52),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tone.radiusControl)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Tone.ink,
        side: const BorderSide(color: Tone.line),
        minimumSize: const Size(0, 48),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tone.radiusControl)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Tone.ink,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Tone.surface,
      side: const BorderSide(color: Tone.line),
      labelStyle: const TextStyle(fontSize: 12.5, color: Tone.inkSoft, fontWeight: FontWeight.w500),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tone.radiusPill)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Tone.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 66,
      indicatorColor: Tone.tint(Tone.accent, 0.18),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontSize: 11.5,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? Tone.accent : Tone.muted,
          )),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected) ? Tone.accent : Tone.muted,
          )),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Tone.accent),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(backgroundColor: Tone.surface),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: Tone.accent, selectionColor: Color(0x55D8A657)),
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
