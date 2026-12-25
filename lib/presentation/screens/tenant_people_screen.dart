import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/booking.dart';
import '../../data/repositories/tenant_repository.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/tenant_cubit.dart';
import '../blocs/tenant_lists_cubit.dart';
import '../widgets/async_view.dart';

/// Customers of the business, and the team behind it. Two lists, one screen
/// shape: the same loading, empty and error treatment for both.
class TenantCustomersScreen extends StatelessWidget {
  const TenantCustomersScreen({super.key, required this.repository});

  final TenantRepository repository;

  @override
  Widget build(BuildContext context) => _PeopleList<Customer>(
        repository: repository,
        loader: loadCustomers,
        emptyIcon: Icons.person_outline,
        emptyTitleKey: _EmptyTitle.customers,
        subtitleOf: (customer) => customer.email ?? customer.phone ?? '',
        titleOf: (customer) => customer.name,
      );
}

class TenantTeamScreen extends StatelessWidget {
  const TenantTeamScreen({super.key, required this.repository});

  final TenantRepository repository;

  @override
  Widget build(BuildContext context) => _PeopleList<TeamMember>(
        repository: repository,
        loader: loadTeam,
        emptyIcon: Icons.badge_outlined,
        emptyTitleKey: _EmptyTitle.team,
        subtitleOf: (member) => member.email,
        titleOf: (member) => member.name,
        trailingOf: (member) => member.role,
      );
}

enum _EmptyTitle { customers, team }

class _PeopleList<T> extends StatelessWidget {
  const _PeopleList({
    required this.repository,
    required this.loader,
    required this.emptyIcon,
    required this.emptyTitleKey,
    required this.titleOf,
    required this.subtitleOf,
    this.trailingOf,
  });

  final TenantRepository repository;
  final Future<List<T>> Function(TenantRepository, String) loader;
  final IconData emptyIcon;
  final _EmptyTitle emptyTitleKey;
  final String Function(T) titleOf;
  final String Function(T) subtitleOf;
  final String Function(T)? trailingOf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tenantId = context.watch<TenantCubit>().state.tenantId;
    if (tenantId == null) return Center(child: Text(l10n.dashSelectBusiness));

    return BlocProvider<TenantListCubit<T>>(
      create: (_) => TenantListCubit<T>(loader: () => loader(repository, tenantId))..load(),
      child: BlocBuilder<TenantListCubit<T>, TenantListState<T>>(
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: () => context.read<TenantListCubit<T>>().load(),
            child: AsyncView<List<T>>(
              state: state.items,
              onRetry: () => context.read<TenantListCubit<T>>().load(),
              emptyIcon: emptyIcon,
              emptyTitle: emptyTitleKey == _EmptyTitle.team ? l10n.dashNoTeam : l10n.dashNoCustomers,
              emptyHint: emptyTitleKey == _EmptyTitle.team ? l10n.dashNoTeamHint : l10n.dashNoCustomersHint,
              builder: (context, items) => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final trailing = trailingOf?.call(item);
                  return Card(
                    child: ListTile(
                      title: Text(titleOf(item)),
                      subtitle: Text(subtitleOf(item)),
                      trailing: trailing == null ? null : Chip(label: Text(trailing)),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
