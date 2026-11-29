import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neolabs_flutter/neolabs_flutter.dart';

Widget _app({
  required bool fromLanding,
  bool ready = true,
  NeoHomeBannerStrings? strings,
  VoidCallback? onBack,
}) => MaterialApp(
  builder: (context, child) => NeoHomeBanner(
    ready: ready,
    fromLanding: fromLanding,
    duration: const Duration(seconds: 5),
    onBack: onBack,
    strings: strings,
    child: child!,
  ),
  home: const Scaffold(body: Text('app')),
);

void main() {
  testWidgets('shows nothing when the app was opened directly', (tester) async {
    await tester.pumpWidget(_app(fromLanding: false));
    await tester.pump();
    expect(find.text(NeoHomeBannerStrings.english.back), findsNothing);
  });

  testWidgets('offers the homepage for a few seconds, then fades out', (
    tester,
  ) async {
    var backs = 0;
    await tester.pumpWidget(_app(fromLanding: true, onBack: () => backs++));
    await tester.pump();
    expect(find.text(NeoHomeBannerStrings.english.message), findsOneWidget);
    await tester.tap(find.text(NeoHomeBannerStrings.english.back));
    expect(backs, 1);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text(NeoHomeBannerStrings.english.back), findsNothing);
    expect(find.text('app'), findsOneWidget);
  });

  testWidgets('waits until the app is ready', (tester) async {
    await tester.pumpWidget(_app(fromLanding: true, ready: false));
    await tester.pump();
    expect(find.text(NeoHomeBannerStrings.english.back), findsNothing);
    await tester.pumpWidget(_app(fromLanding: true, ready: true));
    await tester.pump();
    expect(find.text(NeoHomeBannerStrings.english.back), findsOneWidget);
  });

  test('picks German for a German locale', () {
    expect(
      NeoHomeBannerStrings.forLocale(const Locale('de', 'AT')),
      NeoHomeBannerStrings.german,
    );
    expect(
      NeoHomeBannerStrings.forLocale(const Locale('fr')),
      NeoHomeBannerStrings.english,
    );
    expect(NeoHomeBannerStrings.forLocale(null), NeoHomeBannerStrings.english);
  });

  testWidgets('can be closed and speaks German', (tester) async {
    await tester.pumpWidget(
      _app(fromLanding: true, strings: NeoHomeBannerStrings.german),
    );
    await tester.pump();
    expect(find.text('Zurück zur Startseite'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Zurück zur Startseite'), findsNothing);
  });
}
