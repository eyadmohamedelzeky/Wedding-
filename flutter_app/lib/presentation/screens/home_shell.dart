import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/session.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/catalogue_repository.dart';
import '../../data/repositories/tenant_repository.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/auth_cubit.dart';
import '../blocs/locale_cubit.dart';
import '../blocs/tenant_cubit.dart';
import 'admin_screen.dart';
import 'catalogue_screen.dart';
import 'my_bookings_screen.dart';
import 'tenant_bookings_screen.dart';
import 'tenant_halls_screen.dart';
import 'tenant_overview_screen.dart';
import 'tenant_people_screen.dart';

/// One shell, three surfaces. The destinations come from the session: a
/// customer sees the catalogue and their bookings, a member of a business sees
/// that business, a platform admin sees the platform.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.session,
    required this.catalogue,
    required this.bookings,
    required this.tenants,
    required this.admin,
  });

  final Session session;
  final CatalogueRepository catalogue;
  final BookingRepository bookings;
  final TenantRepository tenants;
  final AdminRepository admin;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _Destination {
  const _Destination(this.label, this.icon, this.builder);

  final String Function(AppLocalizations l10n) label;
  final IconData icon;
  final Widget Function() builder;
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  List<_Destination> _destinations() {
    final destinations = <_Destination>[];
    final membership =
        widget.session.memberships.isNotEmpty ? widget.session.memberships.first : null;

    if (widget.session.user.isPlatformAdmin) {
      destinations.add(_Destination(
        (l10n) => l10n.adminTitle,
        Icons.apartment_outlined,
        () => AdminScreen(repository: widget.admin),
      ));
    }

    if (membership != null) {
      destinations
        ..add(_Destination(
          (l10n) => l10n.dashOverview,
          Icons.dashboard_outlined,
          () => const TenantOverviewScreen(),
        ))
        ..add(_Destination(
          (l10n) => l10n.navHalls,
          Icons.meeting_room_outlined,
          () => TenantHallsScreen(repository: widget.tenants),
        ))
        ..add(_Destination(
          (l10n) => l10n.navBookings,
          Icons.event_note_outlined,
          () => TenantBookingsScreen(repository: widget.tenants),
        ))
        ..add(_Destination(
          (l10n) => l10n.navCustomers,
          Icons.people_outline,
          () => TenantCustomersScreen(repository: widget.tenants),
        ))
        ..add(_Destination(
          (l10n) => l10n.navTeam,
          Icons.badge_outlined,
          () => TenantTeamScreen(repository: widget.tenants),
        ));
    }

    destinations
      ..add(_Destination(
        (l10n) => l10n.navCatalogue,
        Icons.storefront_outlined,
        () => CatalogueScreen(catalogue: widget.catalogue, bookings: widget.bookings),
      ))
      ..add(_Destination(
        (l10n) => l10n.navMyBookings,
        Icons.confirmation_number_outlined,
        () => MyBookingsScreen(repository: widget.bookings),
      ));

    return destinations;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final destinations = _destinations();
    final membership =
        widget.session.memberships.isNotEmpty ? widget.session.memberships.first : null;

    final body = BlocProvider<TenantCubit>(
      create: (_) => TenantCubit(repository: widget.tenants, membership: membership)..load(),
      child: IndexedStack(
        index: _index.clamp(0, destinations.length - 1),
        children: destinations.map((destination) => destination.builder()).toList(),
      ),
    );

    final actions = <Widget>[
      PopupMenuButton<Locale>(
        icon: const Icon(Icons.translate),
        tooltip: l10n.language,
        onSelected: (locale) => context.read<LocaleCubit>().setLocale(locale),
        itemBuilder: (context) => [
          PopupMenuItem<Locale>(value: const Locale('en'), child: Text(l10n.english)),
          PopupMenuItem<Locale>(value: const Locale('ar'), child: Text(l10n.arabic)),
        ],
      ),
      IconButton(
        icon: const Icon(Icons.logout),
        tooltip: l10n.signOut,
        onPressed: () => context.read<AuthCubit>().signOut(),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;
        final current = destinations[_index.clamp(0, destinations.length - 1)];

        if (wide) {
          return Scaffold(
            appBar: AppBar(title: Text(current.label(l10n)), actions: actions),
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index.clamp(0, destinations.length - 1),
                  onDestinationSelected: (value) => setState(() => _index = value),
                  labelType: NavigationRailLabelType.all,
                  destinations: destinations
                      .map((destination) => NavigationRailDestination(
                            icon: Icon(destination.icon),
                            label: Text(destination.label(l10n)),
                          ))
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(title: Text(current.label(l10n)), actions: actions),
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index.clamp(0, destinations.length - 1),
            onDestinationSelected: (value) => setState(() => _index = value),
            destinations: destinations
                .map((destination) => NavigationDestination(
                      icon: Icon(destination.icon),
                      label: destination.label(l10n),
                    ))
                .toList(),
          ),
        );
      },
    );
  }
}
