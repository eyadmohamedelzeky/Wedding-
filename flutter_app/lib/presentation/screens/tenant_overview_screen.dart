import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/formatting.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/tenant_cubit.dart';
import '../widgets/async_view.dart';

/// The business overview: the numbers, the plan and its limits, and a clear
/// warning when the business is not approved yet or the plan has lapsed.
class TenantOverviewScreen extends StatelessWidget {
  const TenantOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = AppFormat.of(context, currencyLabel: l10n.currencyLabel);
    final theme = Theme.of(context);

    return BlocBuilder<TenantCubit, TenantState>(
      builder: (context, state) {
        final membership = state.membership;
        if (membership == null) {
          return Center(child: Text(l10n.dashSelectBusiness));
        }
        final entitlements = state.entitlements.data;

        return RefreshIndicator(
          onRefresh: () => context.read<TenantCubit>().load(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(membership.tenantName, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                '${_roleLabel(l10n, membership.role)} · ${entitlements?.planName ?? membership.plan ?? ''}',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
              ),
              if (membership.tenantStatus == 'pending') ...[
                const SizedBox(height: 12),
                _Notice(
                  icon: Icons.hourglass_top,
                  title: l10n.dashPendingBusiness,
                  body: l10n.dashPendingBusinessBody,
                ),
              ],
              if (membership.isStaff) ...[
                const SizedBox(height: 12),
                _Notice(icon: Icons.lock_outline, title: l10n.dashReadOnly, body: null),
              ],
              const SizedBox(height: 16),
              AsyncView<dynamic>(
                state: state.overview,
                onRetry: () => context.read<TenantCubit>().load(),
                builder: (context, overview) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _Stat(
                              label: l10n.navHalls,
                              value: format.number(overview.halls),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _Stat(
                              label: l10n.navBookings,
                              value: format.number(overview.bookings),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _Stat(
                              label: l10n.navCustomers,
                              value: format.number(overview.customers),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _Stat(
                              label: l10n.dashRevenue,
                              value: format.money(overview.gmvCents),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _Stat(
                        label: l10n.dashCommission,
                        value: format.money(overview.commissionCents),
                      ),
                    ],
                  );
                },
              ),
              if (entitlements != null) ...[
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(l10n.dashPlan, style: theme.textTheme.titleSmall),
                            ),
                            Chip(label: Text(entitlements.planName)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _PlanBar(
                          label: l10n.dashHallsUsed(
                            state.overview.data?.halls ?? 0,
                            entitlements.maxHalls,
                          ),
                          used: state.overview.data?.halls ?? 0,
                          max: entitlements.maxHalls,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  String _roleLabel(AppLocalizations l10n, String role) {
    switch (role) {
      case 'tenant_owner':
        return l10n.roleOwner;
      case 'tenant_manager':
        return l10n.roleManager;
      default:
        return l10n.roleStaff;
    }
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.labelMedium),
            const SizedBox(height: 6),
            Text(value, style: theme.textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}

class _PlanBar extends StatelessWidget {
  const _PlanBar({required this.label, required this.used, required this.max});

  final String label;
  final int used;
  final int max;

  @override
  Widget build(BuildContext context) {
    final fraction = max <= 0 ? 0.0 : (used / max).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        LinearProgressIndicator(value: fraction),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.title, this.body});

  final IconData icon;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  if (body != null) ...[
                    const SizedBox(height: 4),
                    Text(body!, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
