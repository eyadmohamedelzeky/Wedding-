import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api_exception.dart';
import '../../data/models/booking.dart';
import '../../data/repositories/booking_repository.dart';
import '../state/load_state.dart';

class MyBookingsState extends Equatable {
  const MyBookingsState({this.bookings = const LoadState<List<Booking>>()});

  final LoadState<List<Booking>> bookings;

  MyBookingsState copyWith({LoadState<List<Booking>>? bookings}) =>
      MyBookingsState(bookings: bookings ?? this.bookings);

  @override
  List<Object?> get props => [bookings];
}

/// The customer's bookings across every business, from GET /api/me/bookings.
class MyBookingsCubit extends Cubit<MyBookingsState> {
  MyBookingsCubit({required this.repository}) : super(const MyBookingsState());

  final BookingRepository repository;

  Future<void> load() async {
    emit(state.copyWith(bookings: state.bookings.loading()));
    try {
      final bookings = await repository.mine();
      emit(state.copyWith(
        bookings: state.bookings.success(bookings, isEmpty: bookings.isEmpty),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(bookings: state.bookings.failure(error)));
    }
  }
}
