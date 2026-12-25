import '../../core/api_client.dart';
import '../models/booking.dart';
import '../models/json.dart';

/// Customer side bookings: create one, list your own across every business.
class BookingRepository {
  BookingRepository({required this.client});

  final ApiClient client;

  Future<Booking> create({
    required String hallId,
    required DateTime eventDate,
    required int guestCount,
    String? packageId,
    String? notes,
  }) async {
    final json = await client.post('/api/public/bookings', body: {
      'hallId': hallId,
      'eventDate': '${eventDate.year.toString().padLeft(4, '0')}-'
          '${eventDate.month.toString().padLeft(2, '0')}-'
          '${eventDate.day.toString().padLeft(2, '0')}',
      'guestCount': guestCount,
      'packageId': ?packageId,
      'notes': notes ?? '',
    });
    final body = asMap(json);
    final booking = body['booking'] is Map ? asMap(body['booking']) : body;
    return Booking.fromJson(booking);
  }

  Future<List<Booking>> mine() async {
    final json = await client.get('/api/me/bookings');
    return asMapList(asMap(json)['bookings']).map(Booking.fromJson).toList();
  }
}
