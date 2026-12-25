import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api_exception.dart';
import '../../data/models/admin.dart';
import '../../data/repositories/admin_repository.dart';
import '../state/load_state.dart';

class AdminState extends Equatable {
  const AdminState({
    this.tenants = const LoadState<List<TenantSummary>>(),
    this.overview = const LoadState<PlatformOverview>(),
    this.busyTenantId,
  });

  final LoadState<List<TenantSummary>> tenants;
  final LoadState<PlatformOverview> overview;

  /// The business whose approve/suspend call is in flight, so its row can show
  /// a spinner instead of the buttons.
  final String? busyTenantId;

  AdminState copyWith({
    LoadState<List<TenantSummary>>? tenants,
    LoadState<PlatformOverview>? overview,
    String? busyTenantId,
    bool clearBusy = false,
  }) =>
      AdminState(
        tenants: tenants ?? this.tenants,
        overview: overview ?? this.overview,
        busyTenantId: clearBusy ? null : (busyTenantId ?? this.busyTenantId),
      );

  @override
  List<Object?> get props => [tenants, overview, busyTenantId];
}

/// The platform admin surface: every business, the totals, and the four
/// decisions (approve, reject, suspend, reactivate).
class AdminCubit extends Cubit<AdminState> {
  AdminCubit({required this.repository}) : super(const AdminState());

  final AdminRepository repository;

  Future<void> load() async {
    emit(state.copyWith(
      tenants: state.tenants.loading(),
      overview: state.overview.loading(),
    ));
    try {
      final tenants = await repository.tenants();
      emit(state.copyWith(
        tenants: state.tenants.success(tenants, isEmpty: tenants.isEmpty),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(tenants: state.tenants.failure(error)));
    }
    try {
      final overview = await repository.overview();
      emit(state.copyWith(overview: state.overview.success(overview)));
    } on ApiException catch (error) {
      emit(state.copyWith(overview: state.overview.failure(error)));
    }
  }

  Future<void> act(String tenantId, String action) async {
    emit(state.copyWith(busyTenantId: tenantId));
    try {
      await repository.tenantAction(tenantId, action);
      await load();
    } on ApiException catch (error) {
      emit(state.copyWith(tenants: state.tenants.failure(error), clearBusy: true));
    } finally {
      emit(state.copyWith(clearBusy: true));
    }
  }
}
