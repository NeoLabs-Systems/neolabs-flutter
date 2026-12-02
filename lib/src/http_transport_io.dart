import 'package:http/http.dart' as http;

import 'http_transport.dart';
import 'telemetry.dart';

NeoHttpClient createPlatformNeoHttpClient({String? sessionCookieName}) =>
    IoNeoHttpClient(sessionCookieName: sessionCookieName);

class IoNeoHttpClient implements NeoHttpClient {
  IoNeoHttpClient({this.sessionCookieName, http.Client? client})
    : _client = client ?? http.Client();

  final String? sessionCookieName;
  final http.Client _client;
  String? _sessionCookie;

  @override
  Future<NeoHttpResponse> send(
    String method,
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final request = http.Request(method, uri);
    request.headers.addAll(_buildHeaders(headers));
    if (body is String) {
      request.body = body;
    } else if (body is List<int>) {
      request.bodyBytes = body;
    }
    final response = await http.Response.fromStream(
      await _client.send(request),
    );
    _storeCookie(response.headers);
    return NeoHttpResponse(
      statusCode: response.statusCode,
      body: response.body,
      bodyBytes: response.bodyBytes,
      headers: response.headers,
    );
  }

  Map<String, String> _buildHeaders(Map<String, String>? headers) {
    final next = <String, String>{
      ...?headers,
      neoClientHeader: neoClientKind(),
    };
    final cookie = _sessionCookie;
    if (cookie != null && cookie.isNotEmpty) {
      next['Cookie'] = cookie;
    }
    return next;
  }

  void _storeCookie(Map<String, String> headers) {
    final cookieName = sessionCookieName;
    if (cookieName == null || cookieName.isEmpty) return;
    final rawCookie = headers['set-cookie'];
    if (rawCookie == null || rawCookie.isEmpty) return;
    final parsed = neoSessionCookieFromSetCookie(rawCookie, cookieName);
    if (parsed != null) _sessionCookie = parsed;
  }

  @override
  Future<void> close() async => _client.close();

  @override
  void clearSession() => _sessionCookie = null;

  @override
  void restoreSession(String? sessionCookie) {
    final normalized = sessionCookie?.trim() ?? '';
    _sessionCookie = normalized.isEmpty ? null : normalized;
  }

  @override
  String? get sessionCookie => _sessionCookie;
}
