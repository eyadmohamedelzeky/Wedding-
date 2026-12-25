import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/formatting.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/tenant_cubit.dart';
import '../widgets/async_view.dart';
import '../widgets/hall_visual.dart';
import '../widgets/stat_card.dart';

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

        return ContentFrame(
          child: RefreshIndicator(
            onRefresh: () => context.read<TenantCubit>().load(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Text(membership.tenantName,
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  '${_roleLabel(l10n, membership.role)} · ${entitlements?.planName ?? membership.plan ?? ''}',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                if (membership.tenantStatus == 'pending') ...[
                  const SizedBox(height: 14),
                  _Notice(
                    icon: Icons.hourglass_top,
                    title: l10n.dashPendingBusiness,
                    body: l10n.dashPendingBusinessBody,
                  ),
                ],
                if (membership.isStaff) ...[
                  const SizedBox(height: 14),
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
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final wide = constraints.maxWidth >= 700;
                            final cards = <Widget>[
                              StatCard(
                                label: l10n.navHalls,
                                value: format.number(overview.halls),
                                icon: Icons.meeting_room_outlined,
                                tint: HallPalette.violet,
                              ),
                              StatCard(
                                label: l10n.navBookings,
                                value: format.number(overview.bookings),
                                icon: Icons.event_note_outlined,
                                tint: const Color(0xFF0F766E),
                              ),
                              StatCard(
                                label: l10n.navCustomers,
                                value: format.number(overview.customers),
                                icon: Icons.people_outline,
                                tint: const Color(0xFF1D4ED8),
                              ),
                              StatCard(
                                label: l10n.dashRevenue,
                                value: format.money(overview.gmvCents),
                                icon: Icons.payments_outlined,
                                tint: const Color(0xFFB45309),
                              ),
                            ];
                            if (wide) {
                              return IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    for (var i = 0; i < cards.length; i++) ...[
                                      if (i > 0) const SizedBox(width: 12),
                                      Expanded(child: cards[i]),
                                    ],
                                  ],
                                ),
                              );
                            }
                            // Two even rows: the tiles keep the same height even
                            // when one label wraps and another does not.
                            return Column(
                              children: [
                                IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(child: cards[0]),
                                      const SizedBox(width: 12),
                                      Expanded(child: cards[1]),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(child: cards[2]),
                                      const SizedBox(width: 12),
                                      Expanded(child: cards[3]),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, inner) {
                            final commission = StatCard(
                              label: l10n.dashCommission,
                              value: format.money(overview.commissionCents),
                              icon: Icons.percent,
                              tint: const Color(0xFFBE185D),
                            );
                            final statuses = _StatusBreakdown(
                              title: l10n.navBookings,
                              rows: overview.bookingsByStatus,
                              labelOf: (status) => _statusLabel(l10n, status),
                            );
                            if (inner.maxWidth >= 700) {
                              return IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(child: commission),
                                    const SizedBox(width: 12),
                                    Expanded(child: statuses),
                                  ],
                                ),
                              );
                            }
                            return Column(
                              children: [
                                commission,
                                const SizedBox(height: 12),
                                statuses,
                              ],
                            );
                          },
                        ),
                      ],
                    );
                  },
                ),
                if (entitlements != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: HallPalette.violet.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.workspace_premium_outlined,
                                  size: 18, color: HallPalette.violet),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(l10n.dashPlan,
                                      style: theme.textTheme.labelMedium?.copyWith(
                                          color: theme.colorScheme.onSurfaceVariant)),
                                  Text(entitlements.planName,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: HallPalette.violet.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                _subscriptionLabel(l10n, entitlements.subscriptionStatus),
                                style: theme.textTheme.labelSmall?.copyWith(
                                    color: HallPalette.deep, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.dashHallsUsed(
                                    state.overview.data?.halls ?? 0, entitlements.maxHalls),
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            if (entitlements.currentPeriodEnd != null)
                              Text(
                                format.date(entitlements.currentPeriodEnd),
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            minHeight: 8,
                            value: entitlements.maxHalls <= 0
                                ? 0
                                : ((state.overview.data?.halls ?? 0) / entitlements.maxHalls)
                                    .clamp(0.0, 1.0),
                            backgroundColor: HallPalette.page,
                            color: HallPalette.violet,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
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

  static String _statusLabel(AppLocalizations l10n, String status) {
    switch (status) {
      case 'confirmed':
        return l10n.statusConfirmed;
      case 'cancelled':
        return l10n.statusCancelled;
      case 'completed':
        return l10n.statusCompleted;
      default:
        return l10n.statusPending;
    }
  }

  String _subscriptionLabel(AppLocalizations l10n, String status) {
    switch (status) {
      case 'active':
        return l10n.statusActive;
      case 'expired':
        return l10n.statusExpired;
      case 'trial':
        return l10n.statusTrial;
      default:
        return status;
    }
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(HallPalette.gold.withValues(alpha: 0.10), Colors.white),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HallPalette.gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: const Color(0xFF92400E)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                if (body != null) ...[
                  const SizedBox(height: 4),
                  Text(body!, style: theme.textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What the bookings are doing right now: pending, confirmed, cancelled. Real
/// numbers from the API, drawn as small bars so the overview has some shape.
class _StatusBreakdown extends StatelessWidget {
  const _StatusBreakdown({required this.title, required this.rows, required this.labelOf});

  final String title;
  final Map<String, int> rows;
  final String Function(String status) labelOf;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = rows.values.fold<int>(0, (sum, value) => sum + value);
    final order = ['pending', 'confirmed', 'completed', 'cancelled'];
    final colors = <String, Color>{
      'pending': const Color(0xFFB45309),
      'confirmed': const Color(0xFF0F766E),
      'completed': HallPalette.violet,
      'cancelled': const Color(0xFF9CA3AF),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.labelMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 10),
          if (total == 0)
            Text('—', style: theme.textTheme.bodyMedium)
          else
            for (final status in order.where((status) => (rows[status] ?? 0) > 0))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 84,
                      child: Text(labelOf(status), style: theme.textTheme.bodySmall),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          minHeight: 8,
                          value: (rows[status] ?? 0) / total,
                          backgroundColor: HallPalette.page,
                          color: colors[status] ?? HallPalette.violet,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('${rows[status]}', style: theme.textTheme.bodySmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
