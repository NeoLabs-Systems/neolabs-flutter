import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neolabs_flutter/neolabs_flutter.dart';

class _FakeTransport implements NeoAccountTransport {
  final List<({String method, String path, Map<String, dynamic>? body})> calls =
      [];
  Map<String, dynamic> nextResponse = const <String, dynamic>{};

  @override
  Future<Map<String, dynamic>> json(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    calls.add((method: method, path: path, body: body));
    return nextResponse;
  }

  @override
  Future<NeoDownload> download(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async => NeoDownload(
    bytes: Uint8List(0),
    filename: 'unused',
    mimeType: 'application/octet-stream',
  );
}

void main() {
  test('NeoAdminUsersClient uses configured routes and payloads', () async {
    final transport = _FakeTransport();
    final client = NeoAdminUsersClient(
      transport,
      routes: const NeoAdminUsersRoutes.v1(),
    );

    transport.nextResponse = <String, dynamic>{
      'temporaryPassword': 'Temp!Password1234',
      'mustChangePassword': true,
    };
    final created = await client.createUser(
      username: 'alice',
      email: 'alice@example.com',
      isAdmin: false,
      extra: const <String, dynamic>{
        'teamPermissions': <String>['keys.view'],
      },
    );
    expect(created.temporaryPassword, 'Temp!Password1234');
    expect(created.mustChangePassword, isTrue);
    expect(transport.calls.last.path, '/api/v1/admin/users');
    expect(transport.calls.last.body?['teamPermissions'], <String>['keys.view']);

    transport.nextResponse = <String, dynamic>{
      'link': 'https://router.example.com/app/?login=tok',
      'token': 'tok',
      'expiresAt': '2026-12-02T12:15:00Z',
    };
    final link = await client.createLoginLink('user-1');
    expect(link.token, 'tok');
    expect(transport.calls.last.path, '/api/v1/admin/users/user-1/login-link');

    await client.redeemLoginLink('tok');
    expect(transport.calls.last.path, '/api/v1/auth/login-link');
    expect(transport.calls.last.body?['token'], 'tok');
  });

  testWidgets('showNeoCreateUserDialog submits draft with extra payload', (
    tester,
  ) async {
    NeoCreateUserDraft? submitted;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showNeoCreateUserDialog(
                context,
                extraBuilder: (_, _) => const Text('Team slot'),
                extraPayload: () => const <String, dynamic>{'teamPreset': 'keys'},
                onSubmit: (draft) async {
                  submitted = draft;
                  return null;
                },
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Team slot'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'carol');
    await tester.enterText(find.byType(TextField).at(1), 'carol@example.com');
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'Create user'));
    await tester.pumpAndSettle();

    expect(submitted, isNotNull);
    expect(submitted!.username, 'carol');
    expect(submitted!.email, 'carol@example.com');
    expect(submitted!.password, isNull);
    expect(submitted!.extra['teamPreset'], 'keys');
  });

  testWidgets('NeoForcePasswordChangeScreen validates matching passwords', (
    tester,
  ) async {
    String? changedTo;
    await tester.pumpWidget(
      MaterialApp(
        home: NeoForcePasswordChangeScreen(
          username: 'carol',
          onSignOut: () {},
          onSubmit: (current, next) async {
            changedTo = next;
            return null;
          },
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), 'TempPass!1234');
    await tester.enterText(find.byType(TextField).at(1), 'NewStrongPass!2026');
    await tester.enterText(find.byType(TextField).at(2), 'DifferentPass!2026');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Update password'));
    await tester.pump();
    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(changedTo, isNull);

    await tester.enterText(find.byType(TextField).at(2), 'NewStrongPass!2026');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Update password'));
    await tester.pump();
    expect(changedTo, 'NewStrongPass!2026');
  });
}
