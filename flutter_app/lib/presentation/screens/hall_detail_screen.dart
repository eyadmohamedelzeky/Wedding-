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
import '../widgets/hall_visual.dart';
import 'booking_screen.dart';
import '../../core/design.dart';

/// One hall: a gradient hero, the facts, then packages, services and offers as
/// cards, and the way into booking.
class HallDetailScreen extends StatelessWidget {
  const HallDetailScreen({
    super.key,
    required this.hallId,
    required this.catalogue,
    required this.bookings,
  });

  final String hallId;
  final CatalogueRepository catalogue;
  final BookingRepository bookings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return BlocProvider<HallCubit>(
      create: (_) => HallCubit(repository: catalogue, hallId: hallId)..load(),
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.navBrowse)),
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

    return ContentFrame(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _Hero(hall: hall, format: format),
          const SizedBox(height: 16),
          _Card(
            title: l10n.hallAbout,
            child: Text(hall.displayDescription(arabic), style: theme.textTheme.bodyMedium),
          ),
          if (hall.displayAmenities(arabic).isNotEmpty)
            _Card(
              title: l10n.hallAmenities,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: hall
                    .displayAmenities(arabic)
                    .map((item) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Tone.page,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7)),
                          ),
                          child: Text(item, style: theme.textTheme.labelMedium),
                        ))
                    .toList(),
              ),
            ),
          if (hall.offers.isNotEmpty)
            _Card(
              title: l10n.hallOffers,
              child: Column(
                children: hall.offers
                    .map((offer) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: HallPalette.gold.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  l10n.hallDiscount(offer.discountPercent),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: const Color(0xFF7C2D12),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(offer.displayTitle(arabic),
                                        style: theme.textTheme.bodyLarge),
                                    if (offer.endsAt != null)
                                      Text(
                                        '${l10n.hallOfferUntil} ${format.date(offer.endsAt)}',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                            color: theme.colorScheme.onSurfaceVariant),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            ),
          _Card(
            title: l10n.hallPackages,
            child: hall.packages.isEmpty
                ? Text(l10n.hallNoPackages, style: theme.textTheme.bodyMedium)
                : Column(
                    children: hall.packages
                        .map((pkg) => Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Tone.page,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          pkg.displayName(arabic),
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        format.money(pkg.priceCents),
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    l10n.capacityGuests(pkg.guestCapacity),
                                    style: theme.textTheme.bodySmall
                                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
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
                            ))
                        .toList(),
                  ),
          ),
          if (hall.services.isNotEmpty)
            _Card(
              title: l10n.hallServices,
              child: Column(
                children: [
                  for (var index = 0; index < hall.services.length; index++) ...[
                    if (index > 0)
                      Divider(height: 20, color: theme.colorScheme.outlineVariant),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(hall.services[index].displayName(arabic),
                                  style: theme.textTheme.bodyLarge),
                              Text(
                                _unitLabel(l10n, hall.services[index].unit),
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          format.money(hall.services[index].priceCents),
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            icon: const Icon(Icons.event_available),
            label: Text(l10n.hallBookNow),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BlocProvider<BookingCubit>(
                  create: (_) => BookingCubit(repository: bookings),
                  child: BookingScreen(hall: hall),
                ),
              ),
            ),
          ),
        ],
      ),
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

class _Hero extends StatelessWidget {
  const _Hero({required this.hall, required this.format});

  final Hall hall;
  final AppFormat format;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final arabic = format.isArabic;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          HallBanner(
            name: hall.displayName(arabic),
            height: 220,
            radius: BorderRadius.zero,
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topCenter,
                  end: AlignmentDirectional.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 18,
            end: 18,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hall.displayName(arabic),
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '${hall.business?.displayName(arabic) ?? ''} · ${hall.displayCity(arabic)}',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HeroChip(
                      icon: Icons.groups_outlined,
                      text: l10n.capacityGuests(hall.capacity),
                    ),
                    _HeroChip(
                      icon: Icons.payments_outlined,
                      text: '${l10n.priceFrom} ${format.money(hall.basePriceCents)}',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 6),
          Text(text,
              style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
