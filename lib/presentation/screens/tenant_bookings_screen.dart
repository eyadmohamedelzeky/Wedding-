import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api_exception.dart';
import '../../core/formatting.dart';
import '../../data/models/booking.dart';
import '../../data/repositories/tenant_repository.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/tenant_cubit.dart';
import '../blocs/tenant_lists_cubit.dart';
import '../widgets/async_view.dart';

/// Bookings for the business, with the status moves the API allows:
/// pending -> confirmed or cancelled, confirmed -> completed or cancelled.
class TenantBookingsScreen extends StatelessWidget {
  const TenantBookingsScreen({super.key, required this.repository});

  final TenantRepository repository;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tenant = context.watch<TenantCubit>().state;
    final tenantId = tenant.tenantId;
    if (tenantId == null) return Center(child: Text(l10n.dashSelectBusiness));
    final canChange = tenant.membership?.canChangeBookingStatus ?? false;

    return BlocProvider<TenantListCubit<Booking>>(
      create: (_) => TenantListCubit<Booking>(loader: () => loadBookings(repository, tenantId))..load(),
      child: BlocBuilder<TenantListCubit<Booking>, TenantListState<Booking>>(
        builder: (context, state) {
          final format = AppFormat.of(context, currencyLabel: l10n.currencyLabel);
          return RefreshIndicator(
            onRefresh: () => context.read<TenantListCubit<Booking>>().load(),
            child: AsyncView<List<Booking>>(
              state: state.items,
              onRetry: () => context.read<TenantListCubit<Booking>>().load(),
              emptyIcon: Icons.event_busy_outlined,
              emptyTitle: l10n.dashNoBookings,
              emptyHint: l10n.dashNoBookingsHint,
              builder: (context, bookings) => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: bookings.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final booking = bookings[index];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(booking.hall?.name ?? '',
                                    style: Theme.of(context).textTheme.titleSmall),
                              ),
                              Chip(label: Text(_statusLabel(l10n, booking.status))),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${format.date(booking.eventDate)} · '
                            '${l10n.capacityGuests(booking.guestCount)} · '
                            '${format.money(booking.totalCents)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (booking.customer != null)
                            Text(booking.customer!.name,
                                style: Theme.of(context).textTheme.bodySmall),
                          if (canChange && booking.nextStatuses.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: booking.nextStatuses
                                  .map((status) => OutlinedButton(
                                        onPressed: () => _move(context, tenantId, booking, status),
                                        child: Text(_actionLabel(l10n, status)),
                                      ))
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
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

  Future<void> _move(BuildContext context, String tenantId, Booking booking, String status) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<TenantListCubit<Booking>>();
    try {
      await repository.setBookingStatus(tenantId, booking.id, status);
      await cubit.load();
      messenger.showSnackBar(SnackBar(content: Text(l10n.dashStatusChanged)));
    } on ApiException catch (error) {
      final text = error.isPermissionDenied ? l10n.dashPermissionDenied : l10n.errorGeneric;
      messenger.showSnackBar(SnackBar(content: Text(text)));
    }
  }

  String _statusLabel(AppLocalizations l10n, String status) {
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

  String _actionLabel(AppLocalizations l10n, String status) {
    switch (status) {
      case 'confirmed':
        return l10n.dashMarkConfirmed;
      case 'completed':
        return l10n.dashMarkCompleted;
      default:
        return l10n.dashMarkCancelled;
    }
  }
}
