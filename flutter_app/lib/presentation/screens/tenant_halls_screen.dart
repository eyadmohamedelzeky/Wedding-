import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api_exception.dart';
import '../../core/formatting.dart';
import '../../data/models/catalogue.dart';
import '../../data/repositories/tenant_repository.dart';
import '../../l10n/app_localizations.dart';
import '../blocs/tenant_cubit.dart';
import '../blocs/tenant_lists_cubit.dart';
import '../widgets/async_view.dart';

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
              builder: (context, halls) => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: halls.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final hall = halls[index];
                  return Card(
                    child: ListTile(
                      title: Text(hall.displayName(format.isArabic)),
                      subtitle: Text(
                        '${hall.displayCity(format.isArabic)} · '
                        '${l10n.capacityGuests(hall.capacity)} · '
                        '${format.money(hall.basePriceCents)}',
                      ),
                      trailing: canManage
                          ? FilledButton.tonal(
                              onPressed: () => _toggle(context, tenantId, hall),
                              child: Text(l10n.dashPublish),
                            )
                          : const Icon(Icons.lock_outline, size: 18),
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

  Future<void> _toggle(BuildContext context, String tenantId, Hall hall) async {
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<TenantListCubit<Hall>>();
    final message = AppLocalizations.of(context);
    final published = hall.status == 'published';
    try {
      await repository.setHallPublished(tenantId, hall.id, !published);
      await cubit.load();
    } on ApiException catch (error) {
      final text = error.code == 'PERMISSION_DENIED' ? message.dashPermissionDenied : message.errorGeneric;
      messenger.showSnackBar(SnackBar(content: Text(text)));
    }
  }
}
