import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api_exception.dart';
import '../../data/models/booking.dart';
import '../../data/models/session.dart';
import '../../data/repositories/tenant_repository.dart';
import '../state/load_state.dart';

class TenantState extends Equatable {
  const TenantState({
    this.membership,
    this.entitlements = const LoadState<Entitlements>(),
    this.overview = const LoadState<TenantOverview>(),
  });

  final Membership? membership;
  final LoadState<Entitlements> entitlements;
  final LoadState<TenantOverview> overview;

  String? get tenantId => membership?.tenantId;

  bool has(String feature) => entitlements.data?.has(feature) ?? false;

  TenantState copyWith({
    Membership? membership,
    LoadState<Entitlements>? entitlements,
    LoadState<TenantOverview>? overview,
  }) =>
      TenantState(
        membership: membership ?? this.membership,
        entitlements: entitlements ?? this.entitlements,
        overview: overview ?? this.overview,
      );

  @override
  List<Object?> get props => [membership, entitlements, overview];
}

/// The selected business: its plan, its limits, and the numbers on the
/// overview. Every gated action in the UI asks this state first, so a Basic
/// business is never offered something the server will refuse.
class TenantCubit extends Cubit<TenantState> {
  TenantCubit({required this.repository, Membership? membership})
      : super(TenantState(membership: membership));

  final TenantRepository repository;

  void select(Membership membership) {
    emit(TenantState(membership: membership));
    load();
  }

  Future<void> load() async {
    final tenantId = state.tenantId;
    if (tenantId == null) return;
    emit(state.copyWith(
      entitlements: state.entitlements.loading(),
      overview: state.overview.loading(),
    ));

    try {
      final entitlements = await repository.entitlements(tenantId);
      emit(state.copyWith(entitlements: state.entitlements.success(entitlements)));
    } on ApiException catch (error) {
      emit(state.copyWith(entitlements: state.entitlements.failure(error)));
    }

    try {
      final overview = await repository.overview(tenantId);
      emit(state.copyWith(overview: state.overview.success(overview)));
    } on ApiException catch (error) {
      emit(state.copyWith(overview: state.overview.failure(error)));
    }
  }
}
