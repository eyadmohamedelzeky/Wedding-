import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/formatting.dart';
import '../../data/models/catalogue.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/catalogue_repository.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/catalogue_cubit.dart';
import '../widgets/async_view.dart';
import '../widgets/hall_visual.dart';
import 'hall_detail_screen.dart';
import '../../core/design.dart';

/// The public catalogue: every approved hall from every business, with the
/// filters the API supports (city, minimum capacity, a free date, search).
class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen({super.key, required this.catalogue, required this.bookings});

  final CatalogueRepository catalogue;
  final BookingRepository bookings;

  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  final _searchController = TextEditingController();
  final _capacityController = TextEditingController();
  DateTime? _date;
  String? _city;

  @override
  void initState() {
    super.initState();
    context.read<CatalogueCubit>().load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  void _apply() {
    final capacity = int.tryParse(_capacityController.text.trim());
    context.read<CatalogueCubit>().applyFilter(
          CatalogueFilter(
            city: _city,
            minCapacity: capacity,
            date: _date,
            search: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
          ),
        );
  }

  void _reset() {
    _searchController.clear();
    _capacityController.clear();
    setState(() {
      _city = null;
      _date = null;
    });
    context.read<CatalogueCubit>().clearFilters();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() => _date = picked);
      _apply();
    }
  }

  void _openHall(Hall hall) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HallDetailScreen(
          hallId: hall.id,
          catalogue: widget.catalogue,
          bookings: widget.bookings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = AppFormat.of(context, currencyLabel: l10n.currencyLabel);

    return BlocBuilder<CatalogueCubit, CatalogueState>(
      builder: (context, state) {
        final page = state.halls.data;
        return ContentFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: _FilterCard(
                  searchController: _searchController,
                  capacityController: _capacityController,
                  date: _date,
                  onCityChanged: (value) {
                    setState(() => _city = value);
                    _apply();
                  },
                  onPickDate: _pickDate,
                  onApply: _apply,
                  onReset: _reset,
                ),
              ),
              if (page != null && page.total > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: Text(
                    l10n.resultsCount(page.total),
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
              Expanded(
                child: AsyncView<HallPage>(
                  state: state.halls,
                  onRetry: () => context.read<CatalogueCubit>().load(),
                  emptyIcon: Icons.search_off,
                  emptyTitle: l10n.catalogueEmpty,
                  emptyHint: l10n.catalogueEmptyHint,
                  builder: (context, data) => RefreshIndicator(
                    onRefresh: () => context.read<CatalogueCubit>().load(),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        // Cards get room to breathe on a wide screen instead of
                        // stretching into a full-width row.
                        final columns = constraints.maxWidth >= 1180
                            ? 3
                            : constraints.maxWidth >= 760
                                ? 2
                                : 1;
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columns,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                            mainAxisExtent: 392,
                          ),
                          itemCount: data.items.length,
                          itemBuilder: (context, index) {
                            final hall = data.items[index];
                            return _HallCard(
                              hall: hall,
                              format: format,
                              onTap: () => _openHall(hall),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilterCard extends StatelessWidget {
  const _FilterCard({
    required this.searchController,
    required this.capacityController,
    required this.date,
    required this.onCityChanged,
    required this.onPickDate,
    required this.onApply,
    required this.onReset,
  });

  final TextEditingController searchController;
  final TextEditingController capacityController;
  final DateTime? date;
  final ValueChanged<String?> onCityChanged;
  final VoidCallback onPickDate;
  final VoidCallback onApply;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Tone.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => onApply(),
            decoration: InputDecoration(
              labelText: l10n.filterSearch,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: null,
                  decoration: InputDecoration(labelText: l10n.filterCity),
                  items: [
                    DropdownMenuItem<String?>(value: null, child: Text(l10n.all)),
                    DropdownMenuItem<String?>(value: 'Cairo', child: Text(l10n.cityCairo)),
                    DropdownMenuItem<String?>(value: 'Giza', child: Text(l10n.cityGiza)),
                    DropdownMenuItem<String?>(
                        value: 'Alexandria', child: Text(l10n.cityAlexandria)),
                    DropdownMenuItem<String?>(
                        value: 'El Mansurah', child: Text(l10n.cityMansurah)),
                  ],
                  onChanged: onCityChanged,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: capacityController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.filterCapacity,
                    hintText: l10n.filterCapacityHint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPickDate,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(
                    date == null
                        ? l10n.filterDate
                        : '${date!.year}-${date!.month.toString().padLeft(2, '0')}-'
                            '${date!.day.toString().padLeft(2, '0')}',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onApply,
                  icon: const Icon(Icons.search, size: 18),
                  label: Text(l10n.filterApply),
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(onPressed: onReset, child: Text(l10n.filterReset)),
          ),
        ],
      ),
    );
  }
}

/// A hall card: gradient header with the hall's mark, then the name, the
/// business, the key facts, and a price row with the action. Deliberately the
/// same shape as the web card so the two products look like one thing.
class _HallCard extends StatelessWidget {
  const _HallCard({required this.hall, required this.format, required this.onTap});

  final Hall hall;
  final AppFormat format;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final arabic = format.isArabic;
    final offer = hall.offers.isEmpty ? null : hall.offers.first;

    return Material(
      color: Tone.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HallBanner(
                name: hall.displayName(arabic),
                height: 168,
                badge: offer == null
                    ? null
                    : Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: HallPalette.gold,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          l10n.hallDiscount(offer.discountPercent),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hall.displayName(arabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hall.business?.displayName(arabic) ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          _Meta(icon: Icons.place_outlined, text: hall.displayCity(arabic)),
                          _Meta(
                            icon: Icons.groups_outlined,
                            text: l10n.capacityGuests(hall.capacity),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: hall
                            .displayAmenities(arabic)
                            .take(2)
                            .map((amenity) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Tone.surfaceSunken,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(amenity, style: theme.textTheme.labelSmall),
                                ))
                            .toList(),
                      ),
                      const Spacer(),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  l10n.priceFrom,
                                  style: theme.textTheme.labelSmall
                                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    format.money(hall.basePriceCents),
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: onTap,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                            ),
                            child: Text(l10n.viewHall),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(text, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
