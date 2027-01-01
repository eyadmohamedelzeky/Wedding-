import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api_exception.dart';
import '../../core/design.dart';
import '../../core/formatting.dart';
import '../../data/models/catalogue.dart';
import '../../data/repositories/tenant_repository.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/tenant_cubit.dart';
import '../blocs/tenant_lists_cubit.dart';
import '../widgets/async_view.dart';
import '../widgets/hall_visual.dart';

/// The business halls, with publish/unpublish. The server still enforces the
/// permission and the plan limit; the UI just does not offer what it knows the
/// server will refuse.
class TenantHallsScreen extends StatelessWidget {
  const TenantHallsScreen({super.key, required this.repository});

  final TenantRepository repository;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tenant = context.watch<TenantCubit>().state;
    final tenantId = tenant.tenantId;
    if (tenantId == null) return Center(child: Text(l10n.dashSelectBusiness));

    return BlocProvider<TenantListCubit<Hall>>(
      create: (_) => TenantListCubit<Hall>(loader: () => loadHalls(repository, tenantId))..load(),
      child: BlocBuilder<TenantListCubit<Hall>, TenantListState<Hall>>(
        builder: (context, state) {
          final canManage = tenant.membership?.canManageHalls ?? false;
          final format = AppFormat.of(context, currencyLabel: l10n.currencyLabel);
          return RefreshIndicator(
            onRefresh: () => context.read<TenantListCubit<Hall>>().load(),
            child: AsyncView<List<Hall>>(
              state: state.items,
              onRetry: () => context.read<TenantListCubit<Hall>>().load(),
              emptyIcon: Icons.meeting_room_outlined,
              emptyTitle: l10n.dashNoHalls,
              emptyHint: l10n.dashNoHallsHint,
              builder: (context, halls) => ContentFrame(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  itemCount: halls.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final hall = halls[index];
                    final published = hall.status == 'published';
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          HallBanner(
                            name: hall.displayName(format.isArabic),
                            height: 132,
                            radius: BorderRadius.zero,
                            badge: _StatusPill(
                              label: published ? l10n.dashPublished : l10n.dashUnpublished,
                              published: published,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(hall.displayName(format.isArabic),
                                          style: Theme.of(context).textTheme.titleLarge),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${hall.displayCity(format.isArabic)} · '
                                        '${l10n.capacityGuests(hall.capacity)} · '
                                        '${format.money(hall.basePriceCents)}',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                if (canManage)
                                  FilledButton.tonal(
                                    onPressed: () => _toggle(context, tenantId, hall),
                                    child: Text(published ? l10n.dashUnpublish : l10n.dashPublish),
                                  )
                                else
                                  const Icon(Icons.lock_outline, size: 18),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _toggle(BuildContext context, String tenantId, Hall hall) async {
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<TenantListCubit<Hall>>();
    final message = AppLocalizations.of(context);
    final published = hall.status == 'published';
    try {
      await repository.setHallPublished(tenantId, hall.id, !published);
      await cubit.load();
      messenger.showSnackBar(SnackBar(
        content: Text(!published ? message.dashPublished : message.dashUnpublished),
      ));
    } on ApiException catch (error) {
      final text = error.code == 'PERMISSION_DENIED' ? message.dashPermissionDenied : message.errorGeneric;
      messenger.showSnackBar(SnackBar(content: Text(text)));
    }
  }
}

/// The hall's live state, on the card where the change happens.
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.published});

  final String label;
  final bool published;

  @override
  Widget build(BuildContext context) {
    final color = published ? Tone.success : Tone.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Tone.ink.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(Tone.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}
