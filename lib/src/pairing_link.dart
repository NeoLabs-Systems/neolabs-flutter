/// Shared QR pairing link parsing and formatting across NeoLabs apps.
///
/// Supports both native custom-scheme links (`<scheme>://pair?server=…&code=…`)
/// and web fallback links (`https://<server>/app/pair?code=…`).
library;

/// Parsed QR pairing link carrying a target [server] URI and single-use [code].
class NeoPairingLinkData {
  const NeoPairingLinkData({
    required this.scheme,
    required this.server,
    required this.code,
  });

  /// Custom app URI scheme (e.g. `neoagent`, `neocloud`, `neorecall`).
  final String scheme;

  /// The server base URI without a trailing slash.
  final Uri server;

  /// The single-use pairing code (32+ base64url characters).
  final String code;

  /// Native app link encoded into QR codes.
  Uri get appLink => Uri(
    scheme: scheme,
    host: 'pair',
    queryParameters: <String, String>{
      'server': server.toString(),
      'code': code,
    },
  );
}

final RegExp _neoPairCodePattern = RegExp(r'^[A-Za-z0-9_-]{32,}$');

/// Parses a scanned or pasted pairing link for [scheme] (e.g. `neoagent` or
/// `neocloud`) or a web fallback link (`https://<server>/app/pair?code=…`).
NeoPairingLinkData? parseNeoPairingLink(String raw, {required String scheme}) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null) return null;
  final Uri? server;
  if (uri.scheme == scheme) {
    if (uri.host != 'pair' || (uri.path.isNotEmpty && uri.path != '/')) {
      return null;
    }
    server = _normalizeServer(uri.queryParameters['server'] ?? '');
  } else if (uri.scheme == 'http' || uri.scheme == 'https') {
    final path = _trimTrailingSlash(uri.path);
    if (!path.endsWith('/app/pair')) return null;
    server = _normalizeServer(
      uri
          .replace(
            path: path.substring(0, path.length - '/app/pair'.length),
            query: '',
            fragment: '',
          )
          .toString(),
    );
  } else {
    return null;
  }
  final code = uri.queryParameters['code'] ?? '';
  if (server == null || !_neoPairCodePattern.hasMatch(code)) return null;
  return NeoPairingLinkData(scheme: scheme, server: server, code: code);
}

/// Web fallback URL carrying [code] to a browser when the native app is absent.
Uri neoPairingWebLink(Uri server, String code) => server.replace(
  path: '${_trimTrailingSlash(server.path)}/app/pair',
  queryParameters: <String, String>{'code': code},
);

/// Extracts the pairing code from a launch URI (`…/app/pair?code=…`), or null.
String? neoPairCodeFromLaunchUri(Uri? uri) {
  if (uri == null) return null;
  final segments = uri.pathSegments
      .where((segment) => segment.isNotEmpty)
      .toList();
  if (segments.length < 2 ||
      segments.last != 'pair' ||
      segments[segments.length - 2] != 'app') {
    return null;
  }
  return (uri.queryParameters['code'] ?? '').trim();
}

/// Formats a countdown duration as `"4:59"` or `"0:00"` once expired.
String formatNeoCountdown(Duration left) {
  final seconds = left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  final minutes = seconds ~/ 60;
  return '$minutes:${(seconds % 60).toString().padLeft(2, '0')}';
}

Uri? _normalizeServer(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      (uri.scheme != 'https' && uri.scheme != 'http') ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: _trimTrailingSlash(uri.path),
  );
}

String _trimTrailingSlash(String path) =>
    path.endsWith('/') ? path.substring(0, path.length - 1) : path;
