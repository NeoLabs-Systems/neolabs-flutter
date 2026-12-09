import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neolabs_flutter/neolabs_flutter.dart';

void main() {
  testWidgets('NeoSensitiveBlur blurs until hovered and re-blurs on exit', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: NeoSensitiveBlur(child: Text('alice@example.com')),
          ),
        ),
      ),
    );

    expect(find.byType(ImageFiltered), findsOneWidget);

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);

    await gesture.moveTo(tester.getCenter(find.text('alice@example.com')));
    await tester.pumpAndSettle();
    expect(find.byType(ImageFiltered), findsNothing);

    await gesture.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(find.byType(ImageFiltered), findsOneWidget);
  });

  testWidgets('NeoSensitiveBlur toggles reveal on tap', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: NeoSensitiveBlur(child: Text('192.168.1.42'))),
        ),
      ),
    );

    expect(find.byType(ImageFiltered), findsOneWidget);

    await tester.tap(find.text('192.168.1.42'));
    await tester.pumpAndSettle();
    expect(find.byType(ImageFiltered), findsNothing);

    await tester.tap(find.text('192.168.1.42'));
    await tester.pumpAndSettle();
    expect(find.byType(ImageFiltered), findsOneWidget);
  });

  testWidgets('NeoSensitiveBlur is a no-op when disabled', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: NeoSensitiveBlur(
              enabled: false,
              child: Text('public-value'),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(ImageFiltered), findsNothing);
  });

  testWidgets('NeoSensitiveBlur.field blurs inside the field until focused', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: NeoSensitiveBlur.field(
                child: TextField(
                  decoration: InputDecoration(labelText: 'Email'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // The field itself is never filtered, only what lies behind the pane.
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.byType(ImageFiltered), findsNothing);
    final field = tester.getRect(find.byType(TextField));
    final pane = tester.getRect(find.byType(BackdropFilter));
    expect(pane.left, greaterThan(field.left));
    expect(pane.top, greaterThan(field.top));

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);
  });
}
