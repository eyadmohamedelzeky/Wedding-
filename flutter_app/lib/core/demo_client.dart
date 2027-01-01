import 'dart:convert';

import 'package:http/http.dart' as http;

import 'demo_data.dart';

/// An offline stand-in for the REST API, used by the self-contained demo build
/// that is published to GitHub Pages.
///
/// It answers the same paths with responses captured from the seeded backend, so
/// every repository, bloc and screen runs unchanged with no server behind it.
/// Writes (publish a hall, move a booking, approve a business, create a booking)
/// are applied to the in-memory copy, so the demo behaves like the real app for
/// as long as the tab is open.
class DemoClient extends http.BaseClient {
  DemoClient();

  static const String demoPassword = 'Password123!';

  static const Map<String, String> _accounts = <String, String>{
    'owner@nilegrand.test': 'owner',
    'manager@demo.test': 'manager',
    'staff@demo.test': 'staff',
    'customer@demo.test': 'customer',
    'admin@demo.test': 'admin',
  };

  final Map<String, dynamic> _state = <String, dynamic>{};
  int _serial = 0;

  dynamic _doc(String key) =>
      _state.putIfAbsent(key, () => jsonDecode(demoFixtures[key]!));

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    final method = request.method;
    Map<String, dynamic>? body;
    if (request is http.Request && request.body.isNotEmpty) {
      final decoded = jsonDecode(request.body);
      if (decoded is Map<String, dynamic>) body = decoded;
    }
    final auth = request.headers['Authorization'] ??
        request.headers['authorization'] ??
        '';
    final token = auth.startsWith('Bearer ') ? auth.substring(7) : '';
    final account = token.startsWith('demo:') ? token.substring(5) : '';

    try {
      final result = _route(method, path, body, account);
      if (result == null) {
        return _json(404, {
          'error': {'code': 'NOT_FOUND', 'message': 'Not found.'},
        });
      }
      return _json(200, result);
    } on _DemoAuthError catch (error) {
      return _json(401, {
        'error': {'code': 'INVALID_CREDENTIALS', 'message': error.message},
      });
    }
  }

  dynamic _route(
    String method,
    String path,
    Map<String, dynamic>? body,
    String account,
  ) {
    if (path == '/api/auth/login' && method == 'POST') {
      final email = ((body?['email'] as String?) ?? '').trim().toLowerCase();
      final password = (body?['password'] as String?) ?? '';
      final key = _accounts[email];
      if (key == null || password != demoPassword) {
        throw const _DemoAuthError('That email and password do not match.');
      }
      final me = _doc('${key}_me') as Map<String, dynamic>;
      return {
        'token': 'demo:$email',
        'user': me['user'],
        'memberships': me['memberships'],
      };
    }

    final key = _accounts[account];
    if (account.isEmpty || key == null) {
      throw const _DemoAuthError('Your session ended. Sign in again.');
    }

    if (path == '/api/auth/me' && method == 'GET') {
      final me = _doc('${key}_me') as Map<String, dynamic>;
      return {'user': me['user'], 'memberships': me['memberships']};
    }

    if (path == '/api/tenants' && method == 'GET') {
      if (key == 'admin') return {'tenants': <dynamic>[]};
      return _doc('${key}_tenants');
    }

    if (path == '/api/public/halls' && method == 'GET') {
      return _doc('customer_halls');
    }
    if (path.startsWith('/api/public/halls/') && method == 'GET') {
      return _doc('customer_hall');
    }
    if (path == '/api/public/bookings' && method == 'POST') {
      return {'booking': _createBooking(body)};
    }
    if (path == '/api/me/bookings' && method == 'GET') {
      return _doc('customer_bookings');
    }

    if (path == '/api/admin/tenants' && method == 'GET') {
      return _doc('admin_tenants');
    }
    if (path == '/api/admin/analytics' && method == 'GET') {
      return _doc('admin_analytics');
    }
    final adminAction =
        RegExp(r'^/api/admin/tenants/([^/]+)/([a-z]+)$').firstMatch(path);
    if (adminAction != null && method == 'POST') {
      return {'tenant': _adminAction(adminAction.group(1)!, adminAction.group(2)!)};
    }

    final tenant = RegExp(r'^/api/tenants/([^/]+)(/[^?]*)?$').firstMatch(path);
    if (tenant != null) {
      final tenantId = tenant.group(1)!;
      final rest = tenant.group(2) ?? '';
      final base = tenantId == demoTenantTwo ? 't2' : 'owner';

      switch (rest) {
        case '/entitlements':
          return _doc('${base}_entitlements');
        case '/analytics':
          return _doc('${base}_analytics');
        case '/halls':
          return _doc('${base}_halls');
        case '/bookings':
          return _doc('${base}_bookings');
        case '/customers':
          return _doc('${base}_customers');
        case '/members':
          return _doc('${base}_members');
      }

      final publish =
          RegExp(r'^/halls/([^/]+)/publish$').firstMatch(rest);
      if (publish != null && method == 'POST') {
        return {'hall': _publish(base, publish.group(1)!, body?['published'] == true)};
      }
      final status = RegExp(r'^/bookings/([^/]+)/status$').firstMatch(rest);
      if (status != null && method == 'PATCH') {
        return {'booking': _setStatus(base, status.group(1)!, '${body?['status']}')};
      }
    }

    return null;
  }

  Map<String, dynamic> _publish(String base, String hallId, bool published) {
    final doc = _doc('${base}_halls') as Map<String, dynamic>;
    final halls = (doc['halls'] as List).cast<Map<String, dynamic>>();
    final hall = halls.firstWhere((h) => h['id'] == hallId,
        orElse: () => <String, dynamic>{'id': hallId});
    hall['published'] = published;
    return hall;
  }

  Map<String, dynamic> _setStatus(String base, String bookingId, String status) {
    final doc = _doc('${base}_bookings') as Map<String, dynamic>;
    final bookings = (doc['bookings'] as List).cast<Map<String, dynamic>>();
    final booking = bookings.firstWhere((b) => b['id'] == bookingId,
        orElse: () => <String, dynamic>{'id': bookingId});
    booking['status'] = status;
    booking['updatedAt'] = DateTime.now().toUtc().toIso8601String();
    return booking;
  }

  Map<String, dynamic> _adminAction(String tenantId, String action) {
    final doc = _doc('admin_tenants') as Map<String, dynamic>;
    final tenants = (doc['tenants'] as List).cast<Map<String, dynamic>>();
    final tenant = tenants.firstWhere((t) => t['id'] == tenantId,
        orElse: () => <String, dynamic>{'id': tenantId});
    tenant['status'] = switch (action) {
      'approve' || 'activate' => 'approved',
      'reject' => 'rejected',
      'suspend' => 'suspended',
      _ => tenant['status'],
    };
    return tenant;
  }

  Map<String, dynamic> _createBooking(Map<String, dynamic>? body) {
    final hallsDoc = _doc('customer_halls') as Map<String, dynamic>;
    final items = (hallsDoc['items'] as List).cast<Map<String, dynamic>>();
    final hallId = '${body?['hallId']}';
    final hall = items.firstWhere((h) => h['id'] == hallId,
        orElse: () => items.first);
    final tenant = (hall['tenant'] as Map).cast<String, dynamic>();
    final guests = (body?['guestCount'] as num?)?.toInt() ?? 100;
    final booking = <String, dynamic>{
      'id': 'demo-booking-${++_serial}',
      'tenantId': tenant['id'],
      'tenant': {
        'id': tenant['id'],
        'name': tenant['name'],
        'slug': tenant['slug'],
      },
      'hall': {
        'id': hall['id'],
        'name': hall['name'],
        'city': hall['city'],
      },
      'package': null,
      'eventDate': '${body?['eventDate']}T00:00:00.000Z',
      'guestCount': guests,
      'totalCents': (hall['basePriceCents'] as num?)?.toInt() ?? 0,
      'status': 'pending',
      'source': 'public',
      'notes': '${body?['notes'] ?? ''}',
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };
    final mine = _doc('customer_bookings') as Map<String, dynamic>;
    (mine['bookings'] as List).insert(0, booking);
    return booking;
  }

  http.StreamedResponse _json(int status, Object? body) {
    final bytes = utf8.encode(jsonEncode(body));
    return http.StreamedResponse(
      Stream<List<int>>.value(bytes),
      status,
      headers: const {'content-type': 'application/json; charset=utf-8'},
      contentLength: bytes.length,
    );
  }
}

class _DemoAuthError implements Exception {
  const _DemoAuthError(this.message);

  final String message;
}
