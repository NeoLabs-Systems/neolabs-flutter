import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:neolabs_flutter/neolabs_flutter.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('paletteOf', () {
    testWidgets('respects Theme.of(context).brightness over platform brightness', (
      tester,
    ) async {
      NeoLabsPalette? resolved;
      await tester.pumpWidget(
        MaterialApp(
          theme: NeoLabsTheme.build(Brightness.light),
          darkTheme: NeoLabsTheme.build(Brightness.dark),
          themeMode: ThemeMode.dark,
          home: Builder(
            builder: (context) {
              resolved = paletteOf(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(resolved, same(darkPalette));
      expect(resolved!.textMuted, const Color(0xFF838D7D));
      expect(resolved!.onAccent, const Color(0xFF14110A));

      await tester.pumpWidget(
        MaterialApp(
          theme: NeoLabsTheme.build(Brightness.light),
          darkTheme: NeoLabsTheme.build(Brightness.dark),
          themeMode: ThemeMode.light,
          home: Builder(
            builder: (context) {
              resolved = paletteOf(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(resolved, same(lightPalette));
      expect(resolved!.textMuted, const Color(0xFF656B5D));
      expect(resolved!.onAccent, const Color(0xFFFFFFFF));
    });
  });

  group('NeoThemeModeController', () {
    test('encodes, parses, and persists changes', () async {
      String? persisted;
      final ctrl = NeoThemeModeController(
        initial: parseNeoThemeMode('dark'),
        onPersist: (encoded) async => persisted = encoded,
      );
      expect(ctrl.mode, ThemeMode.dark);
      await ctrl.setMode(ThemeMode.light);
      expect(ctrl.mode, ThemeMode.light);
      expect(persisted, 'light');
      expect(parseNeoThemeMode('unknown'), ThemeMode.system);
    });
  });

  group('NeoApiException.fromResponse', () {
    test('parses canonical nested error envelope', () {
      final ex = NeoApiException.fromResponse(
        429,
        '{"error":{"code":"RATE_LIMITED","message":"Slow down","requestId":"req-123","details":{"limit":10}}}',
        headers: const {'retry-after': '15'},
      );
      expect(ex.statusCode, 429);
      expect(ex.code, 'RATE_LIMITED');
      expect(ex.message, 'Slow down');
      expect(ex.requestId, 'req-123');
      expect(ex.details, {'limit': 10});
      expect(ex.retryAfter, const Duration(seconds: 15));
    });

    test('falls back to legacy flat error envelope and X-Request-Id header', () {
      final ex = NeoApiException.fromResponse(
        401,
        '{"error":"Unauthorized","code":"AUTH_REQUIRED"}',
        headers: const {'X-Request-Id': 'hdr-456'},
      );
      expect(ex.statusCode, 401);
      expect(ex.message, 'Unauthorized');
      expect(ex.code, 'AUTH_REQUIRED');
      expect(ex.requestId, 'hdr-456');
    });
  });

  group('neoSessionCookieFromSetCookie', () {
    test('extracts target cookie even when Expires contains commas', () {
      const header =
          'other=1; Path=/, neocloud.sid=s%3Aabc123; Expires=Wed, 21 Oct 2026 07:28:00 GMT; HttpOnly';
      expect(
        neoSessionCookieFromSetCookie(header, 'neocloud.sid'),
        'neocloud.sid=s%3Aabc123',
      );
    });
  });

  group('evaluateNeoPasswordStrength', () {
    test('accepts strong password and rejects common/app/user patterns', () {
      final strong = evaluateNeoPasswordStrength(
        password: r'C0rrect!Horse#Battery99',
        username: 'alice',
      );
      expect(strong.isAcceptable, isTrue);
      expect(strong.score, 4);

      final weak = evaluateNeoPasswordStrength(
        password: 'neocloudPassword1!',
        username: 'alice',
      );
      expect(weak.isAcceptable, isFalse);
      expect(weak.obviousPattern, isTrue);
    });
  });

  group('parseNeoPairingLink', () {
    test('parses custom scheme and web fallback links', () {
      const code = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-';
      final app = parseNeoPairingLink(
        'neocloud://pair?server=https%3A%2F%2Fcloud.example.com%2F&code=$code',
        scheme: 'neocloud',
      );
      expect(app, isNotNull);
      expect(app!.server.toString(), 'https://cloud.example.com');
      expect(app.code, code);

      final web = parseNeoPairingLink(
        'https://cloud.example.com/sub/app/pair?code=$code',
        scheme: 'neocloud',
      );
      expect(web, isNotNull);
      expect(web!.server.toString(), 'https://cloud.example.com/sub');
      expect(formatNeoCountdown(const Duration(seconds: 65)), '1:05');
    });
  });

  group('NeoSidebarShell', () {
    testWidgets('renders brand card, items, and account footer', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: NeoLabsTheme.build(Brightness.dark),
          home: Scaffold(
            body: NeoSidebarShell(
              header: const NeoSidebarBrandCard(
                logo: Icon(Icons.bolt),
                appName: 'NeoApp',
                eyebrow: 'CONTROL SURFACE',
              ),
              items: [
                NeoSidebarButton(
                  label: 'Home',
                  icon: Icons.home_outlined,
                  active: true,
                  onTap: () {},
                ),
              ],
              footer: const NeoSidebarAccountCard(
                name: 'Ada',
                subtitle: 'ada@example.com',
              ),
            ),
          ),
        ),
      );
      expect(find.text('NeoApp'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Ada'), findsOneWidget);
    });
  });
}
