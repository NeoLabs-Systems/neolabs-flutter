import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neolabs_flutter/neolabs_flutter.dart';
import 'package:neolabs_flutter/src/mascot/mascot_frames.dart';

void main() {
  test('every mood has frames', () {
    for (final mood in MascotMood.values) {
      expect(MascotClips.forMood(mood).frames, isNotEmpty);
      expect(
        MascotClips.keyFrame(mood).dots.length,
        MascotFrame.gridSize * MascotFrame.gridSize,
      );
    }
  });

  test('every assistant mood has a face', () {
    for (final mood in NeoAssistantMood.values) {
      expect(MascotMood.values, contains(mascotMoodOf(mood)));
    }
  });

  testWidgets('the assistant avatar names its product for screen readers', (
    tester,
  ) async {
    final avatar = neoMascotAvatar(product: 'NeoCloud');
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) =>
              avatar(context, NeoAssistantMood.thinking, 40, animate: false),
        ),
      ),
    );
    expect(find.bySemanticsLabel('NeoCloud: thinking'), findsOneWidget);
  });
}
