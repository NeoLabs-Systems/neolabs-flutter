import 'http_transport.dart';

NeoHttpClient createPlatformNeoHttpClient({String? sessionCookieName}) {
  throw UnsupportedError('No HTTP client implementation for this platform.');
}
