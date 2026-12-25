import '../../core/api_client.dart';
import '../models/booking.dart';
import '../models/catalogue.dart';
import '../models/json.dart';
import '../models/session.dart';

/// Everything inside one business. Every call carries the tenant id in the
/// path; the server checks the caller's membership, so the id alone is never
/// enough to read another business.
class TenantRepository {
  TenantRepository({required this.client});

  final ApiClient client;

  Future<List<Membership>> tenants() async {
    final json = await client.get('/api/tenants');
    return asMapList(asMap(json)['tenants']).map(Membership.fromJson).toList();
  }

  Future<Entitlements> entitlements(String tenantId) async {
    final json = await client.get('/api/tenants/$tenantId/entitlements');
    return Entitlements.fromJson(asMap(asMap(json)['entitlements']));
  }

  Future<TenantOverview> overview(String tenantId) async {
    final json = await client.get('/api/tenants/$tenantId/analytics');
    return TenantOverview.fromJson(asMap(json));
  }

  Future<List<Hall>> halls(String tenantId) async {
    final json = await client.get('/api/tenants/$tenantId/halls');
    return asMapList(asMap(json)['halls']).map(Hall.fromJson).toList();
  }

  Future<void> setHallPublished(String tenantId, String hallId, bool published) async {
    await client.post('/api/tenants/$tenantId/halls/$hallId/publish', body: {'published': published});
  }

  Future<List<Booking>> bookings(String tenantId, {String? status}) async {
    final json = await client.get('/api/tenants/$tenantId/bookings', query: {'status': status});
    return asMapList(asMap(json)['bookings']).map(Booking.fromJson).toList();
  }

  Future<void> setBookingStatus(String tenantId, String bookingId, String status) async {
    await client.patch(
      '/api/tenants/$tenantId/bookings/$bookingId/status',
      body: {'status': status},
    );
  }

  Future<List<Customer>> customers(String tenantId) async {
    final json = await client.get('/api/tenants/$tenantId/customers');
    return asMapList(asMap(json)['customers']).map(Customer.fromJson).toList();
  }

  Future<({List<TeamMember> members, List<PendingInvite> invites})> team(String tenantId) async {
    final json = await client.get('/api/tenants/$tenantId/members');
    final body = asMap(json);
    return (
      members: asMapList(body['members']).map(TeamMember.fromJson).toList(),
      invites: asMapList(body['pendingInvites']).map(PendingInvite.fromJson).toList(),
    );
  }
}
