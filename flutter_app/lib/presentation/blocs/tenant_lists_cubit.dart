import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api_exception.dart';
import '../../data/models/booking.dart';
import '../../data/models/catalogue.dart';
import '../../data/repositories/tenant_repository.dart';
import '../state/load_state.dart';

/// One list inside a business (halls, bookings, customers, team).
///
/// The four lists behave the same way, so they share one cubit with a loader
/// function. Each screen creates its own instance with the loader it needs.
class TenantListState<T> extends Equatable {
  TenantListState({LoadState<List<T>>? items}) : items = items ?? LoadState<List<T>>();

  final LoadState<List<T>> items;

  TenantListState<T> copyWith({LoadState<List<T>>? items}) =>
      TenantListState<T>(items: items ?? this.items);

  @override
  List<Object?> get props => [items];
}

class TenantListCubit<T> extends Cubit<TenantListState<T>> {
  TenantListCubit({required this.loader}) : super(TenantListState<T>());

  final Future<List<T>> Function() loader;

  Future<void> load() async {
    emit(state.copyWith(items: state.items.loading()));
    try {
      final items = await loader();
      emit(state.copyWith(items: state.items.success(items, isEmpty: items.isEmpty)));
    } on ApiException catch (error) {
      emit(state.copyWith(items: state.items.failure(error)));
    }
  }
}

/// Convenience loaders, so screens do not build closures inline.
Future<List<Hall>> loadHalls(TenantRepository repository, String tenantId) =>
    repository.halls(tenantId);

Future<List<Booking>> loadBookings(TenantRepository repository, String tenantId, {String? status}) =>
    repository.bookings(tenantId, status: status);

Future<List<Customer>> loadCustomers(TenantRepository repository, String tenantId) =>
    repository.customers(tenantId);

Future<List<TeamMember>> loadTeam(TenantRepository repository, String tenantId) async =>
    (await repository.team(tenantId)).members;
