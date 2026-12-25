import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wedding_halls_app/core/api_client.dart';
import 'package:wedding_halls_app/core/api_exception.dart';

ApiClient clientWith(MockClient mock, {String? token}) =>
    ApiClient(httpClient: mock, baseUrl: 'http://api.test', token: token);

void main() {
  group('ApiClient', () {
    test('sends the bearer token and parses JSON', () async {
      late http.Request captured;
      final mock = MockClient((request) async {
        captured = request;
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final result = await clientWith(mock, token: 'abc123').get('/api/auth/me');

      expect(captured.headers['Authorization'], 'Bearer abc123');
      expect(captured.url.toString(), 'http://api.test/api/auth/me');
      expect(result, {'ok': true});
    });

    test('adds query parameters and skips empty ones', () async {
      late http.Request captured;
      final mock = MockClient((request) async {
        captured = request;
        return http.Response('{"items":[]}', 200);
      });

      await clientWith(mock).get('/api/public/halls', query: {
        'city': 'Cairo',
        'capacity': 300,
        'date': null,
        'q': '',
      });

      expect(captured.url.queryParameters, {'city': 'Cairo', 'capacity': '300'});
    });

    test('maps an API error body to its machine code', () async {
      final mock = MockClient((_) async => http.Response(
            jsonEncode({
              'error': {'code': 'PLAN_LIMIT_REACHED', 'message': 'Your plan allows 1 hall'},
            }),
            402,
          ));

      await expectLater(
        clientWith(mock).post('/api/tenants/t/halls', body: {'name': 'New'}),
        throwsA(isA<ApiException>()
            .having((e) => e.code, 'code', 'PLAN_LIMIT_REACHED')
            .having((e) => e.isPlanLimit, 'isPlanLimit', true)
            .having((e) => e.statusCode, 'statusCode', 402)),
      );
    });

    test('calls onUnauthenticated when the session is rejected', () async {
      var called = false;
      final mock = MockClient((_) async => http.Response(
            jsonEncode({
              'error': {'code': 'UNAUTHENTICATED', 'message': 'Authentication required'},
            }),
            401,
          ));
      final client = clientWith(mock)..onUnauthenticated = () => called = true;

      await expectLater(client.get('/api/me/bookings'), throwsA(isA<ApiException>()));
      expect(called, isTrue);
    });

    test('turns a network failure into a NETWORK_ERROR code', () async {
      final mock = MockClient((_) async => throw const SocketFailure());

      await expectLater(
        clientWith(mock).get('/api/public/halls'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiException.networkCode)),
      );
    });

    test('does not call onUnauthenticated for a 403', () async {
      var called = false;
      final mock = MockClient((_) async => http.Response(
            jsonEncode({
              'error': {'code': 'PERMISSION_DENIED', 'message': 'Nope'},
            }),
            403,
          ));
      final client = clientWith(mock)..onUnauthenticated = () => called = true;

      await expectLater(client.get('/api/admin/tenants'), throwsA(isA<ApiException>()));
      expect(called, isFalse);
    });
  });
}

class SocketFailure implements Exception {
  const SocketFailure();
}
