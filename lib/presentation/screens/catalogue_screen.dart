import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/formatting.dart';
import '../../data/models/catalogue.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/catalogue_repository.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/catalogue_cubit.dart';
import '../widgets/async_view.dart';
import 'hall_detail_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = AppFormat.of(context, currencyLabel: l10n.currencyLabel);

    return BlocBuilder<CatalogueCubit, CatalogueState>(
      builder: (context, state) {
        final page = state.halls.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FilterBar(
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
            if (page != null && page.total > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  l10n.resultsCount(page.total),
                  style: Theme.of(context).textTheme.bodyMedium,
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
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: data.items.length + (data.hasMore ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index >= data.items.length) {
                        return OutlinedButton(
                          onPressed: () => context.read<CatalogueCubit>().nextPage(),
                          child: Text(l10n.viewHall),
                        );
                      }
                      final hall = data.items[index];
                      return _HallCard(
                        hall: hall,
                        format: format,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => HallDetailScreen(
                              hallId: hall.id,
                              catalogue: widget.catalogue,
                              bookings: widget.bookings,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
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
    return Padding(
      padding: const EdgeInsets.all(16),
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
                    const DropdownMenuItem<String?>(value: 'Cairo', child: Text('Cairo')),
                    const DropdownMenuItem<String?>(value: 'Giza', child: Text('Giza')),
                    const DropdownMenuItem<String?>(
                        value: 'Alexandria', child: Text('Alexandria')),
                    const DropdownMenuItem<String?>(
                        value: 'El Mansurah', child: Text('El Mansurah')),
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
                child: FilledButton(onPressed: onApply, child: Text(l10n.filterApply)),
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

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(hall.displayName(arabic), style: theme.textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          hall.business?.displayName(arabic) ?? '',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: theme.colorScheme.outline),
                        ),
                      ],
                    ),
                  ),
                  if (hall.offers.isNotEmpty)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(l10n.hallDiscount(hall.offers.first.discountPercent)),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _Meta(icon: Icons.place_outlined, text: hall.displayCity(arabic)),
                  _Meta(
                    icon: Icons.groups_outlined,
                    text: l10n.capacityGuests(hall.capacity),
                  ),
                  _Meta(
                    icon: Icons.payments_outlined,
                    text: '${l10n.priceFrom} ${format.money(hall.basePriceCents)}',
                  ),
                ],
              ),
              if (hall.displayAmenities(arabic).isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: hall
                      .displayAmenities(arabic)
                      .take(4)
                      .map((amenity) => Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(amenity),
                          ))
                      .toList(),
                ),
              ],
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
        Icon(icon, size: 16, color: theme.colorScheme.outline),
        const SizedBox(width: 4),
        Text(text, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
