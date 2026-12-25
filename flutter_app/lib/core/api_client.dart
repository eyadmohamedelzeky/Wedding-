import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_exception.dart';
import 'config.dart';

/// One HTTP client for the whole app.
///
/// It owns the base URL, the bearer token and the error mapping, so no screen
/// has to know how the API reports failures.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    this.baseUrl = AppConfig.apiBaseUrl,
    this.token,
  }) : _http = httpClient ?? http.Client();

  final http.Client _http;
  final String baseUrl;
  String? token;

  /// Called when the API answers 401, so the app can drop the session and
  /// send the person back to the login screen.
  void Function()? onUnauthenticated;

  void setToken(String? newToken) => token = newToken;

  Map<String, String> _headers({bool json = false}) {
    final headers = <String, String>{'Accept': 'application/json'};
    if (json) headers['Content-Type'] = 'application/json';
    final current = token;
    if (current != null && current.isNotEmpty) {
      headers['Authorization'] = 'Bearer $current';
    }
    return headers;
  }

  Uri _uri(String path, Map<String, dynamic>? query) {
    final uri = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) return uri;
    final cleaned = <String, String>{};
    query.forEach((key, value) {
      if (value == null) return;
      final text = value is List ? value.join(',') : '$value';
      if (text.isEmpty) return;
      cleaned[key] = text;
    });
    if (cleaned.isEmpty) return uri;
    return uri.replace(queryParameters: {...uri.queryParameters, ...cleaned});
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body, Map<String, dynamic>? query}) =>
      _send('POST', path, body: body, query: query);

  Future<dynamic> patch(String path, {Object? body}) => _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) async {
    final request = http.Request(method, _uri(path, query))
      ..headers.addAll(_headers(json: body != null));
    if (body != null) request.body = jsonEncode(body);

    http.Response response;
    try {
      final streamed = await _http.send(request).timeout(AppConfig.requestTimeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ApiException(
        code: ApiException.networkCode,
        message: 'The server took too long to answer.',
      );
    } catch (_) {
      throw const ApiException(
        code: ApiException.networkCode,
        message: 'Could not reach the server. Check that it is running.',
      );
    }

    final text = response.body;
    final decoded = text.isEmpty ? null : _tryDecode(text);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final error = decoded is Map && decoded['error'] is Map ? decoded['error'] as Map : null;
    final exception = ApiException(
      code: (error?['code'] as String?) ?? 'HTTP_${response.statusCode}',
      message: (error?['message'] as String?) ?? 'Request failed (${response.statusCode}).',
      statusCode: response.statusCode,
    );
    if (exception.isUnauthenticated) onUnauthenticated?.call();
    throw exception;
  }

  dynamic _tryDecode(String text) {
    try {
      return jsonDecode(text);
    } catch (_) {
      return text;
    }
  }

  void dispose() => _http.close();
}
