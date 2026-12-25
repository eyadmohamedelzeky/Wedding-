import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api_exception.dart';
import '../../data/models/catalogue.dart';
import '../../data/repositories/catalogue_repository.dart';
import '../state/load_state.dart';

class CatalogueState extends Equatable {
  const CatalogueState({
    this.halls = const LoadState<HallPage>(),
    this.filter = const CatalogueFilter(),
    this.page = 1,
  });

  final LoadState<HallPage> halls;
  final CatalogueFilter filter;
  final int page;

  CatalogueState copyWith({
    LoadState<HallPage>? halls,
    CatalogueFilter? filter,
    int? page,
  }) =>
      CatalogueState(
        halls: halls ?? this.halls,
        filter: filter ?? this.filter,
        page: page ?? this.page,
      );

  @override
  List<Object?> get props => [halls, filter, page];
}

/// The public catalogue list: filters, paging and the three states.
class CatalogueCubit extends Cubit<CatalogueState> {
  CatalogueCubit({required this.repository}) : super(const CatalogueState());

  final CatalogueRepository repository;

  Future<void> load({bool resetPage = true}) async {
    final page = resetPage ? 1 : state.page;
    emit(state.copyWith(halls: state.halls.loading(), page: page));
    try {
      final result = await repository.search(state.filter, page: page);
      emit(state.copyWith(halls: state.halls.success(result, isEmpty: result.items.isEmpty)));
    } on ApiException catch (error) {
      emit(state.copyWith(halls: state.halls.failure(error)));
    }
  }

  Future<void> applyFilter(CatalogueFilter filter) async {
    emit(state.copyWith(filter: filter, page: 1));
    await load();
  }

  Future<void> clearFilters() => applyFilter(const CatalogueFilter());

  Future<void> nextPage() async {
    final data = state.halls.data;
    if (data == null || !data.hasMore) return;
    emit(state.copyWith(page: state.page + 1));
    await load(resetPage: false);
  }

  Future<void> previousPage() async {
    if (state.page <= 1) return;
    emit(state.copyWith(page: state.page - 1));
    await load(resetPage: false);
  }
}
