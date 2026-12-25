import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/formatting.dart';
import '../../data/models/catalogue.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/catalogue_repository.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/booking_cubit.dart';
import '../blocs/hall_cubit.dart';
import '../widgets/async_view.dart';
import 'booking_screen.dart';

/// One hall, with its packages, services and offers, and the way into booking.
class HallDetailScreen extends StatelessWidget {
  const HallDetailScreen({super.key, required this.hallId, required this.catalogue, required this.bookings});

  final String hallId;
  final CatalogueRepository catalogue;
  final BookingRepository bookings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return BlocProvider<HallCubit>(
      create: (_) => HallCubit(repository: catalogue, hallId: hallId)..load(),
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.navCatalogue)),
        body: BlocBuilder<HallCubit, HallState>(
          builder: (context, state) {
            return AsyncView<Hall>(
              state: state.hall,
              onRetry: () => context.read<HallCubit>().load(),
              builder: (context, hall) => _HallBody(hall: hall, bookings: bookings),
            );
          },
        ),
      ),
    );
  }
}

class _HallBody extends StatelessWidget {
  const _HallBody({required this.hall, required this.bookings});

  final Hall hall;
  final BookingRepository bookings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = AppFormat.of(context, currencyLabel: l10n.currencyLabel);
    final arabic = format.isArabic;
    final theme = Theme.of(context);

    Widget section(String title, List<Widget> children) {
      if (children.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          ...children,
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(hall.displayName(arabic), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          '${hall.business?.displayName(arabic) ?? ''} · ${hall.displayCity(arabic)}',
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(label: Text(l10n.capacityGuests(hall.capacity))),
            Chip(label: Text('${l10n.priceFrom} ${format.money(hall.basePriceCents)}')),
          ],
        ),
        section(l10n.hallAbout, [
          Text(hall.displayDescription(arabic), style: theme.textTheme.bodyMedium),
        ]),
        section(
          l10n.hallAmenities,
          [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: hall
                  .displayAmenities(arabic)
                  .map((item) => Chip(label: Text(item)))
                  .toList(),
            ),
          ],
        ),
        section(
          l10n.hallOffers,
          hall.offers
              .map((offer) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.local_offer_outlined),
                      title: Text(offer.displayTitle(arabic)),
                      subtitle: Text(
                        '${l10n.hallDiscount(offer.discountPercent)}'
                        '${offer.endsAt == null ? '' : ' · ${l10n.hallOfferUntil} ${format.date(offer.endsAt)}'}',
                      ),
                    ),
                  ))
              .toList(),
        ),
        section(
          l10n.hallPackages,
          hall.packages.isEmpty
              ? [Text(l10n.hallNoPackages, style: theme.textTheme.bodyMedium)]
              : hall.packages
                  .map((pkg) => Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(pkg.displayName(arabic),
                                        style: theme.textTheme.titleSmall),
                                  ),
                                  Text(format.money(pkg.priceCents),
                                      style: theme.textTheme.titleSmall),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.capacityGuests(pkg.guestCapacity),
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: theme.colorScheme.outline),
                              ),
                              if (pkg.displayInclusions(arabic).isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  pkg.displayInclusions(arabic).join(' · '),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ))
                  .toList(),
        ),
        section(
          l10n.hallServices,
          hall.services
              .map((service) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(service.displayName(arabic),
                                  style: theme.textTheme.bodyLarge),
                              Text(
                                _unitLabel(l10n, service.unit),
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: theme.colorScheme.outline),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(format.money(service.priceCents), style: theme.textTheme.bodyLarge),
                      ],
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 28),
        FilledButton.icon(
          icon: const Icon(Icons.event_available),
          label: Text(l10n.hallBookNow),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BlocProvider<BookingCubit>(
                create: (_) => BookingCubit(repository: bookings),
                child: BookingScreen(hall: hall),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  String _unitLabel(AppLocalizations l10n, String unit) {
    switch (unit) {
      case 'per_hour':
        return l10n.unitPerHour;
      case 'per_person':
        return l10n.unitPerPerson;
      case 'per_day':
        return l10n.unitPerDay;
      default:
        return l10n.unitPerEvent;
    }
  }
}
