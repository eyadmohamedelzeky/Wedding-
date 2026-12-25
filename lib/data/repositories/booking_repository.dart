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
    final body = <String, dynamic>{
      'hallId': hallId,
      'eventDate': '${eventDate.year.toString().padLeft(4, '0')}-'
          '${eventDate.month.toString().padLeft(2, '0')}-'
          '${eventDate.day.toString().padLeft(2, '0')}',
      'guestCount': guestCount,
      'notes': notes ?? '',
    };
    if (packageId != null && packageId.isNotEmpty) {
      body['packageId'] = packageId;
    }
    final json = await client.post('/api/public/bookings', body: body);
    final response = asMap(json);
    final booking = response['booking'] is Map ? asMap(response['booking']) : response;
    return Booking.fromJson(booking);
  }

  Future<List<Booking>> mine() async {
    final json = await client.get('/api/me/bookings');
    return asMapList(asMap(json)['bookings']).map(Booking.fromJson).toList();
  }
}
