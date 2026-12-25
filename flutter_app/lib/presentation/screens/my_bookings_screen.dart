import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/formatting.dart';
import '../../data/models/booking.dart';
import '../../data/repositories/booking_repository.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/my_bookings_cubit.dart';
import '../widgets/async_view.dart';

/// The customer's own bookings, across every business they booked with, from
/// GET /api/me/bookings.
class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key, required this.repository});

  final BookingRepository repository;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return BlocProvider<MyBookingsCubit>(
      create: (_) => MyBookingsCubit(repository: repository)..load(),
      child: BlocBuilder<MyBookingsCubit, MyBookingsState>(
        builder: (context, state) {
          final format = AppFormat.of(context, currencyLabel: l10n.currencyLabel);
          return RefreshIndicator(
            onRefresh: () => context.read<MyBookingsCubit>().load(),
            child: AsyncView<List<Booking>>(
              state: state.bookings,
              onRetry: () => context.read<MyBookingsCubit>().load(),
              emptyIcon: Icons.event_note_outlined,
              emptyTitle: l10n.myBookingsEmpty,
              emptyHint: l10n.myBookingsEmptyHint,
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
                              Chip(label: Text(_status(l10n, booking.status))),
                            ],
                          ),
                          if (booking.business != null)
                            Text(booking.business!.name,
                                style: Theme.of(context).textTheme.bodySmall),
                          const SizedBox(height: 6),
                          Text(
                            '${format.date(booking.eventDate)} · '
                            '${l10n.capacityGuests(booking.guestCount)} · '
                            '${format.money(booking.totalCents)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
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

  String _status(AppLocalizations l10n, String status) {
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
}
