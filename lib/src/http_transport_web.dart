import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;

import 'http_transport.dart';
import 'telemetry.dart';

NeoHttpClient createPlatformNeoHttpClient({String? sessionCookieName}) =>
    WebNeoHttpClient();

class WebNeoHttpClient implements NeoHttpClient {
  WebNeoHttpClient() : _client = BrowserClient()..withCredentials = true;

  final BrowserClient _client;

  @override
  Future<NeoHttpResponse> send(
    String method,
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final request = http.Request(method, uri);
    if (headers != null) request.headers.addAll(headers);
    request.headers[neoClientHeader] = neoClientKind();
    if (body is String) {
      request.body = body;
    } else if (body is List<int>) {
      request.bodyBytes = body;
    }
    final response = await http.Response.fromStream(
      await _client.send(request),
    );
    return NeoHttpResponse(
      statusCode: response.statusCode,
      body: response.body,
      bodyBytes: response.bodyBytes,
      headers: response.headers,
    );
  }

  @override
  Future<void> close() async => _client.close();

  @override
  void clearSession() {}

  @override
  void restoreSession(String? sessionCookie) {}

  @override
  String? get sessionCookie => null;
}
