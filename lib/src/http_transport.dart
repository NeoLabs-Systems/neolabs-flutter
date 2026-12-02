import 'dart:convert';
import 'dart:typed_data';

import 'http_transport_stub.dart'
    if (dart.library.js_interop) 'http_transport_web.dart'
    if (dart.library.io) 'http_transport_io.dart';

/// Unified API error raised by NeoLabs HTTP clients.
///
/// Parses both the canonical nested error envelope:
/// `{"error": {"code": "...", "message": "...", "requestId": "...", "details": ...}}`
/// and the legacy flat envelope:
/// `{"error": "...", "code": "..."}`.
class NeoApiException implements Exception {
  const NeoApiException({
    required this.statusCode,
    required this.message,
    this.code,
    this.requestId,
    this.details,
    this.retryAfter,
  });

  final int statusCode;
  final String message;
  final String? code;
  final String? requestId;
  final Object? details;
  final Duration? retryAfter;

  factory NeoApiException.fromResponse(
    int statusCode,
    String body, {
    Map<String, String>? headers,
    String fallbackMessage = 'Request failed',
  }) {
    String message = fallbackMessage;
    String? code;
    String? requestId = _headerValue(headers, 'x-request-id');
    Object? details;
    Duration? retryAfter = _parseRetryAfter(_headerValue(headers, 'retry-after'));

    final trimmed = body.trim();
    if (trimmed.isNotEmpty) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          final err = decoded['error'];
          if (err is Map<String, dynamic>) {
            final nestedMsg = err['message']?.toString().trim();
            if (nestedMsg != null && nestedMsg.isNotEmpty) {
              message = nestedMsg;
            }
            final nestedCode = err['code']?.toString().trim();
            if (nestedCode != null && nestedCode.isNotEmpty) {
              code = nestedCode;
            }
            final nestedReqId = err['requestId']?.toString().trim();
            if (nestedReqId != null && nestedReqId.isNotEmpty) {
              requestId = nestedReqId;
            }
            details = err['details'];
          } else if (err is String && err.trim().isNotEmpty) {
            message = err.trim();
          } else {
            final topMsg = decoded['message']?.toString().trim();
            if (topMsg != null && topMsg.isNotEmpty) {
              message = topMsg;
            }
          }
          code ??= decoded['code']?.toString().trim();
          if (code != null && code.isEmpty) code = null;
          requestId ??= decoded['requestId']?.toString().trim();
          if (requestId != null && requestId.isEmpty) requestId = null;
        }
      } catch (_) {
        // Non-JSON response body; keep fallback message.
      }
    }

    return NeoApiException(
      statusCode: statusCode,
      message: message,
      code: code,
      requestId: requestId,
      details: details,
      retryAfter: retryAfter,
    );
  }

  @override
  String toString() => message;
}

String? _headerValue(Map<String, String>? headers, String lowerName) {
  if (headers == null) return null;
  for (final entry in headers.entries) {
    if (entry.key.toLowerCase() == lowerName) {
      final value = entry.value.trim();
      if (value.isNotEmpty) return value;
    }
  }
  return null;
}

Duration? _parseRetryAfter(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final seconds = int.tryParse(raw);
  if (seconds != null && seconds >= 0) {
    return Duration(seconds: seconds);
  }
  return null;
}

/// Raw HTTP response returned by [NeoHttpClient].
class NeoHttpResponse {
  const NeoHttpResponse({
    required this.statusCode,
    required this.body,
    required this.bodyBytes,
    required this.headers,
  });

  final int statusCode;
  final String body;
  final Uint8List bodyBytes;
  final Map<String, String> headers;
}

/// Shared HTTP transport across NeoLabs apps.
///
/// Automatically sends `X-NeoLabs-Client` (`web` or `native`). On web, uses
/// `BrowserClient` with `withCredentials = true`; on native platforms, carries
/// an optional session cookie (when [sessionCookieName] is provided).
abstract class NeoHttpClient {
  Future<NeoHttpResponse> send(
    String method,
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
  });

  Future<void> close();

  void clearSession();

  void restoreSession(String? sessionCookie);

  String? get sessionCookie;
}

/// Picks [cookieName] out of a comma-joined `set-cookie` header.
String? neoSessionCookieFromSetCookie(String rawHeader, String cookieName) {
  for (final cookie in rawHeader.split(RegExp(r',(?=\s*[^;,=\s]+=)'))) {
    final pair = cookie.split(';').first.trim();
    final separatorIndex = pair.indexOf('=');
    if (separatorIndex <= 0) continue;
    final name = pair.substring(0, separatorIndex).trim();
    final value = pair.substring(separatorIndex + 1).trim();
    if (name == cookieName && value.isNotEmpty) {
      return '$name=$value';
    }
  }
  return null;
}

/// Creates a platform [NeoHttpClient]. Pass [sessionCookieName] (e.g.
/// `'neoagent.sid'` or `'neocloud.sid'`) for cookie-authenticated native apps.
NeoHttpClient createNeoHttpClient({String? sessionCookieName}) =>
    createPlatformNeoHttpClient(sessionCookieName: sessionCookieName);
