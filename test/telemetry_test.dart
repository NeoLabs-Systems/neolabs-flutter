import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:neolabs_flutter/neolabs_flutter.dart';

void main() {
  test('counts are summed per event and sent to the own server only', () async {
    final requests = <http.Request>[];
    final t = NeoTelemetry(
      serverUrl: 'https://cloud.example.com/',
      client: MockClient((r) async {
        requests.add(r);
        return http.Response('', 204);
      }),
    );
    t.count('theme_switch', {'theme': 'dark'});
    t.count('theme_switch', {'theme': 'dark'}, 2);
    t.count('theme_switch', {'theme': 'light'});
    t.count('ignored', {}, 0);
    expect(t.pending, 2);
    await t.flush();
    expect(t.pending, 0);
    expect(requests, hasLength(1));
    expect(requests.single.url.toString(), 'https://cloud.example.com/_neolabs/telemetry');
    expect(requests.single.headers[neoClientHeader], 'native');
    final events = (jsonDecode(requests.single.body)['events'] as List).cast<Map<String, dynamic>>();
    final dark = events.firstWhere((e) => e['props']['theme'] == 'dark');
    expect(dark['count'], 3);
    await t.flush();
    expect(requests, hasLength(1), reason: 'nothing pending, nothing sent');
  });

  test('a failing server never throws', () async {
    final t = NeoTelemetry(serverUrl: 'https://x.test', client: MockClient((_) async => throw Exception('offline')));
    t.error();
    await t.flush();
  });

  testWidgets('settings block shows the id and the last payload', (tester) async {
    var resets = 0;
    Map<String, dynamic> status(String id) => {
      'enabled': true,
      'install_id': id,
      'last_sent_at': '2026-11-29T10:00:00Z',
      'last_payload': {'app': 'demo', 'events': []},
    };
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: NeoTelemetrySettings(
            palette: lightPalette,
            load: () async => status('aaaaaaaaaaaaaaaaaaaaaaaaaa'),
            reset: () async {
              resets++;
              return status('bbbbbbbbbbbbbbbbbbbbbbbbbb');
            },
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('aaaaaaaaaaaaaaaaaaaaaaaaaa'), findsOneWidget);
    await tester.tap(find.text('Reset id').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Reset id'));
    await tester.pumpAndSettle();
    expect(resets, 1);
    expect(find.text('bbbbbbbbbbbbbbbbbbbbbbbbbb'), findsOneWidget);
    await tester.tap(find.text('Show what was sent last'));
    await tester.pumpAndSettle();
    expect(find.textContaining('"app": "demo"'), findsOneWidget);
  });
}
