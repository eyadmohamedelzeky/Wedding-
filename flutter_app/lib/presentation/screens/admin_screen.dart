import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/formatting.dart';
import '../../data/models/admin.dart';
import '../../data/repositories/admin_repository.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/admin_cubit.dart';
import '../widgets/async_view.dart';

/// The platform admin surface: the totals, then every business with the
/// decision that fits its state (approve/reject, suspend, reactivate).
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key, required this.repository});

  final AdminRepository repository;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = AppFormat.of(context, currencyLabel: l10n.currencyLabel);

    return BlocProvider<AdminCubit>(
      create: (_) => AdminCubit(repository: repository)..load(),
      child: BlocBuilder<AdminCubit, AdminState>(
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: () => context.read<AdminCubit>().load(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (state.overview.data != null) ...[
                  Row(
                    children: [
                      Expanded(
                        child: _Stat(
                          label: l10n.adminTenants,
                          value: format.number(state.overview.data!.tenants),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Stat(
                          label: l10n.navBookings,
                          value: format.number(state.overview.data!.bookings),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _Stat(
                          label: l10n.adminConfirmedRevenue,
                          value: format.money(state.overview.data!.gmvCents),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Stat(
                          label: l10n.adminPlatformCommission,
                          value: format.money(state.overview.data!.commissionCents),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
                Text(l10n.adminTenants, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                SizedBox(
                  height: 520,
                  child: AsyncView<List<TenantSummary>>(
                    state: state.tenants,
                    onRetry: () => context.read<AdminCubit>().load(),
                    emptyIcon: Icons.domain_disabled_outlined,
                    emptyTitle: l10n.adminNoTenants,
                    builder: (context, tenants) => ListView.separated(
                      itemCount: tenants.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _TenantCard(
                        tenant: tenants[index],
                        busy: state.busyTenantId == tenants[index].id,
                        onAction: (action) => context.read<AdminCubit>().act(tenants[index].id, action),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TenantCard extends StatelessWidget {
  const _TenantCard({required this.tenant, required this.busy, required this.onAction});

  final TenantSummary tenant;
  final bool busy;
  final void Function(String action) onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(tenant.name, style: theme.textTheme.titleSmall)),
                Chip(label: Text(_status(l10n, tenant.status))),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${tenant.city} · ${tenant.plan} · '
              '${l10n.adminTenantCounts}: ${tenant.halls}/${tenant.bookings}',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
            const SizedBox(height: 8),
            if (busy)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else
              Wrap(
                spacing: 8,
                children: [
                  if (tenant.isPending) ...[
                    FilledButton.tonal(
                      onPressed: () => onAction('approve'),
                      child: Text(l10n.adminApprove),
                    ),
                    OutlinedButton(
                      onPressed: () => onAction('reject'),
                      child: Text(l10n.adminReject),
                    ),
                  ],
                  if (tenant.isApproved)
                    OutlinedButton(
                      onPressed: () => onAction('suspend'),
                      child: Text(l10n.adminSuspend),
                    ),
                  if (tenant.isSuspended)
                    FilledButton.tonal(
                      onPressed: () => onAction('activate'),
                      child: Text(l10n.adminReactivate),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  String _status(AppLocalizations l10n, String status) {
    switch (status) {
      case 'approved':
        return l10n.statusApproved;
      case 'suspended':
        return l10n.statusSuspended;
      case 'rejected':
        return l10n.statusRejected;
      default:
        return l10n.statusPending;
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
            Text(value, style: theme.textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}
