import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api_exception.dart';
import '../../data/models/booking.dart';
import '../../data/repositories/booking_repository.dart';

enum BookingStatus { idle, submitting, sent, failed }

class BookingState extends Equatable {
  const BookingState({
    this.status = BookingStatus.idle,
    this.booking,
    this.error,
  });

  final BookingStatus status;
  final Booking? booking;
  final ApiException? error;

  bool get isSubmitting => status == BookingStatus.submitting;
  bool get isSent => status == BookingStatus.sent;

  @override
  List<Object?> get props => [status, booking, error];
}

class BookingCubit extends Cubit<BookingState> {
  BookingCubit({required this.repository}) : super(const BookingState());

  final BookingRepository repository;

  Future<bool> submit({
    required String hallId,
    required DateTime eventDate,
    required int guestCount,
    String? packageId,
    String? notes,
  }) async {
    emit(const BookingState(status: BookingStatus.submitting));
    try {
      final booking = await repository.create(
        hallId: hallId,
        eventDate: eventDate,
        guestCount: guestCount,
        packageId: packageId,
        notes: notes,
      );
      emit(BookingState(status: BookingStatus.sent, booking: booking));
      return true;
    } on ApiException catch (error) {
      emit(BookingState(status: BookingStatus.failed, error: error));
      return false;
    }
  }

  void reset() => emit(const BookingState());
}
