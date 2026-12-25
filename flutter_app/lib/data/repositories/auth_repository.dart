import '../../core/api_client.dart';
import '../../core/token_storage.dart';
import '../models/json.dart';
import '../models/session.dart';

/// Sign in, restore a saved session, sign out.
class AuthRepository {
  AuthRepository({required this.client, required this.storage});

  final ApiClient client;
  final TokenStorage storage;

  Future<Session> login({required String email, required String password}) async {
    final json = await client.post(
      '/api/auth/login',
      body: {'email': email, 'password': password},
    );
    final session = Session.fromJson(asMap(json));
    await storage.writeToken(session.token);
    client.setToken(session.token);
    return session;
  }

  /// Rebuilds the session from a stored token. Returns null when there is none
  /// or when the server rejects it.
  Future<Session?> restore() async {
    final token = await storage.readToken();
    if (token == null || token.isEmpty) return null;
    client.setToken(token);
    final json = await client.get('/api/auth/me');
    final body = asMap(json);
    return Session(
      token: token,
      user: User.fromJson(asMap(body['user'])),
      memberships: asMapList(body['memberships']).map(Membership.fromJson).toList(),
    );
  }

  Future<void> logout() async {
    await storage.clearToken();
    client.setToken(null);
  }
}
