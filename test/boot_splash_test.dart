import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neolabs_flutter/neolabs_flutter.dart';

void main() {
  group('NeoBootSplashMotion', () {
    test('starts as a dim hairline', () {
      for (final l in NeoBootSplashMotion.at(0)) {
        expect(l.weight, 120);
        expect(l.inked, 0);
        expect(l.lit, 0);
      }
    });

    test('inks the word in left to right', () {
      final mid = NeoBootSplashMotion.at(0.6);
      expect(mid.first.inked, greaterThan(mid.last.inked));
      for (final l in NeoBootSplashMotion.at(1.45)) {
        expect(l.inked, closeTo(1, 1e-9));
        expect(l.weight, closeTo(420, 1e-6));
      }
    });

    test('the reading band lifts letters once loading has settled', () {
      // Band centre is over letter 3 at 1.5 + 2.7 * 5/11 s (word fully settled).
      final letters = NeoBootSplashMotion.at(1.5 + 2.7 * 5 / 11);
      expect(letters[3].lit, greaterThan(0.9));
      expect(letters[3].weight, greaterThan(620));
      expect(letters[0].lit, lessThan(0.01));
    });

    test('reduced motion holds a still, inked word', () {
      for (final l in NeoBootSplashMotion.at(null)) {
        expect(l.weight, 420);
        expect(l.color(dim: Colors.black, text: Colors.white, accent: Colors.red), Colors.white);
      }
    });
  });

  testWidgets('NeoBootSplash shows the word and product and animates', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: NeoBootSplash(product: 'NeoAgent')));
    expect(find.text('NEOAGENT'), findsOneWidget);
    expect(find.text('N'), findsOneWidget);
    expect(find.bySemanticsLabel('Loading NeoAgent'), findsOneWidget);

    double weightOf(String ch) =>
        tester.widget<Text>(find.text(ch)).style!.fontVariations!.single.value;
    final before = weightOf('s');
    await tester.pump(const Duration(seconds: 2));
    expect(weightOf('s'), greaterThan(before));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('NeoBootSplash holds still when animations are disabled', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: NeoBootSplash(product: 'NeoCloud', semanticLabel: 'Starting')),
      ),
    );
    expect(find.bySemanticsLabel('Starting'), findsOneWidget);
    final w = tester.widget<Text>(find.text('N')).style!.fontVariations!.single.value;
    expect(w, 420);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
