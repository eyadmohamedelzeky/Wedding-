import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/formatting.dart';
import '../../data/models/catalogue.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/booking_cubit.dart';
import '../widgets/async_view.dart';

/// The booking form. Sends exactly what the API takes, and shows the API's own
/// error code when the server refuses (a taken date, a plan limit, a 401).
class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.hall});

  final Hall hall;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _guestsController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime? _date;
  HallPackage? _package;
  String? _formError;

  @override
  void initState() {
    super.initState();
    _guestsController.text = '100';
    if (widget.hall.packages.isNotEmpty) _package = widget.hall.packages.first;
  }

  @override
  void dispose() {
    _guestsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  /// What the hall or the chosen package costs. The server computes the real
  /// total (offers included) when the booking is created.
  int get _totalCents => _package?.priceCents ?? widget.hall.basePriceCents;

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final guests = int.tryParse(_guestsController.text.trim()) ?? 0;
    setState(() => _formError = null);

    if (_date == null) {
      setState(() => _formError = l10n.bookingPickDate);
      return;
    }
    if (guests < 1 || guests > widget.hall.capacity) {
      setState(() => _formError = l10n.bookingGuestsInvalid);
      return;
    }

    final ok = await context.read<BookingCubit>().submit(
          hallId: widget.hall.id,
          eventDate: _date!,
          guestCount: guests,
          packageId: _package?.id,
          notes: _notesController.text.trim(),
        );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.bookingSent)));
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = AppFormat.of(context, currencyLabel: l10n.currencyLabel);
    final arabic = format.isArabic;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.bookingTitle)),
      body: BlocBuilder<BookingCubit, BookingState>(
        builder: (context, state) {
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(widget.hall.displayName(arabic), style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  '${widget.hall.business?.displayName(arabic) ?? ''} · '
                  '${widget.hall.displayCity(arabic)}',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month, size: 18),
                  label: Text(_date == null ? l10n.bookingPickDate : format.date(_date)),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _guestsController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.bookingGuests,
                    helperText: l10n.capacityGuests(widget.hall.capacity),
                  ),
                ),
                if (widget.hall.packages.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<HallPackage>(
                    initialValue: _package,
                    decoration: InputDecoration(labelText: l10n.bookingPackage),
                    items: widget.hall.packages
                        .map((pkg) => DropdownMenuItem<HallPackage>(
                              value: pkg,
                              child: Text(
                                '${pkg.displayName(arabic)} · ${format.money(pkg.priceCents)}',
                              ),
                            ))
                        .toList(),
                    onChanged: (value) => setState(() => _package = value),
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: l10n.bookingNotes,
                    hintText: l10n.bookingNotesHint,
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(child: Text(l10n.bookingTotal, style: theme.textTheme.titleSmall)),
                        Text(format.money(_totalCents), style: theme.textTheme.titleMedium),
                      ],
                    ),
                  ),
                ),
                if (_formError != null) ...[
                  const SizedBox(height: 12),
                  Text(_formError!, style: TextStyle(color: theme.colorScheme.error)),
                ],
                if (state.status == BookingStatus.failed) ...[
                  const SizedBox(height: 12),
                  Text(
                    AsyncView.errorMessage(context, state.error),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: state.isSubmitting ? null : _submit,
                  child: state.isSubmitting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.bookingSubmit),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
