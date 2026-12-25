import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api_exception.dart';
import '../../data/models/catalogue.dart';
import '../../data/repositories/catalogue_repository.dart';
import '../state/load_state.dart';

class HallState extends Equatable {
  const HallState({this.hall = const LoadState<Hall>()});

  final LoadState<Hall> hall;

  HallState copyWith({LoadState<Hall>? hall}) => HallState(hall: hall ?? this.hall);

  @override
  List<Object?> get props => [hall];
}

class HallCubit extends Cubit<HallState> {
  HallCubit({required this.repository, required this.hallId}) : super(const HallState());

  final CatalogueRepository repository;
  final String hallId;

  Future<void> load() async {
    emit(state.copyWith(hall: state.hall.loading()));
    try {
      final hall = await repository.hall(hallId);
      emit(state.copyWith(hall: state.hall.success(hall)));
    } on ApiException catch (error) {
      emit(state.copyWith(hall: state.hall.failure(error)));
    }
  }
}
