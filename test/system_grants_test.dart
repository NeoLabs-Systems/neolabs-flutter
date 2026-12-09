import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neolabs_flutter/neolabs_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('neolabs/system_grants');
  late String status;
  late List<MethodCall> calls;
  final macOS = TargetPlatformVariant.only(TargetPlatform.macOS);

  setUp(() {
    status = 'missing';
    calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (call.method == 'reset') status = 'missing';
          return call.method == 'status' ? status : null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<void> pumpNotice(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NeoSystemGrantNotice(
            grant: NeoSystemGrant.screenRecording,
            appName: 'NeoTest',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows nothing once granted', (tester) async {
    status = 'granted';
    await pumpNotice(tester);
    expect(find.byType(Text), findsNothing);
  }, variant: macOS);

  testWidgets('missing offers settings and repair', (tester) async {
    await pumpNotice(tester);
    expect(
      find.textContaining('NeoTest needs Screen Recording'),
      findsOneWidget,
    );
    await tester.tap(find.text('Open System Settings'));
    await tester.pumpAndSettle();
    expect(calls.map((call) => call.method), contains('openSettings'));
    expect(calls.last.arguments, <String, Object?>{'grant': 'screenRecording'});
  }, variant: macOS);

  testWidgets('stale repairs and then explains the next step', (tester) async {
    status = 'stale';
    await pumpNotice(tester);
    expect(
      find.textContaining('belongs to the previous version'),
      findsOneWidget,
    );
    await tester.tap(find.text('Repair permission'));
    await tester.pumpAndSettle();
    expect(calls.map((call) => call.method), contains('reset'));
    expect(find.textContaining('Old entry removed'), findsOneWidget);
    expect(find.text('Repair permission'), findsNothing);
  }, variant: macOS);

  test('unsupported off macOS', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final status = await NeoSystemGrants.status(NeoSystemGrant.accessibility);
    debugDefaultTargetPlatformOverride = null;
    expect(status, NeoSystemGrantStatus.unsupported);
    expect(calls, isEmpty);
  });
}
