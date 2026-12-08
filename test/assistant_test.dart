import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neolabs_flutter/neolabs_flutter.dart';

NeoAssistantStrings _strings() => NeoAssistantStrings(
  title: 'Setup help',
  subtitle: '/ app',
  eyebrow: 'Tuesday · Dec 8',
  greeting: 'Good evening',
  intro: 'Ask anything.',
  placeholder: 'Ask…',
  statusLine: 'reads this app only',
  launcherTooltip: 'Open setup help',
  closeLabel: 'Close',
  newChat: 'New chat',
  minimise: 'Minimise',
  thinking: 'Thinking',
  stepsCount: (n) => '$n steps',
  waitingForOk: 'Waiting for your OK:',
  allowOnce: 'Allow once',
  notNow: 'Not now',
  copy: 'Copy',
  copied: 'Copied',
  failed: 'Something went wrong.',
  messageLabel: 'Message',
  sendLabel: 'Send',
);

Widget _avatar(
  BuildContext context,
  NeoAssistantMood mood,
  double size, {
  bool animate = true,
}) => SizedBox(
  key: ValueKey<String>('avatar-${mood.name}'),
  width: size,
  height: size,
);

Widget _app(NeoAssistantController controller, {bool enabled = true}) =>
    MaterialApp(
      theme: NeoLabsTheme.build(Brightness.dark),
      home: Scaffold(
        body: NeoAssistantHost(
          controller: controller,
          strings: _strings(),
          avatarBuilder: _avatar,
          enabled: enabled,
          starters: const <NeoAssistantStarter>[
            NeoAssistantStarter(
              icon: Icons.key_outlined,
              title: 'Make a key',
              caption: 'For an app',
            ),
          ],
          child: const Text('page'),
        ),
      ),
    );

void main() {
  testWidgets('disabled host shows only the page', (tester) async {
    final controller = NeoAssistantController(onSend: (_, _) async {});
    await tester.pumpWidget(_app(controller, enabled: false));
    expect(find.text('page'), findsOneWidget);
    expect(find.byType(NeoAssistantLauncher), findsNothing);
  });

  testWidgets('starter sends, thinks, answers and asks for an OK', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final answer = Completer<void>();
    var allowed = false;
    final controller = NeoAssistantController(
      onSend: (assistant, text) async {
        await answer.future;
        assistant.reply(
          NeoAssistantMessage(
            role: NeoAssistantRole.assistant,
            text: 'Here is the plan for "$text".',
            steps: const <NeoAssistantStep>[
              NeoAssistantStep(
                title: 'Create key',
                status: NeoAssistantStepStatus.needsApproval,
                statusLabel: 'Needs OK',
              ),
            ],
          ),
        );
        assistant.ask(
          NeoAssistantApproval(
            action: 'create key',
            onAllow: () async => allowed = true,
          ),
        );
      },
    );
    await tester.pumpWidget(_app(controller));

    await tester.tap(find.byType(NeoAssistantLauncher));
    await tester.pumpAndSettle();
    expect(controller.isOpen, isTrue);
    expect(find.text('Good evening'), findsOneWidget);

    await tester.tap(find.text('Make a key'));
    await tester.pump();
    expect(controller.thinking, isTrue);
    expect(find.byType(NeoTypingBubble), findsOneWidget);

    answer.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Here is the plan for "Make a key".'), findsOneWidget);
    expect(find.text('Needs OK'), findsOneWidget);
    expect(controller.mood, NeoAssistantMood.waiting);

    await tester.tap(find.text('Allow once'));
    await tester.pump();
    expect(allowed, isTrue);
    expect(controller.approval, isNull);
  });

  testWidgets('a failed answer shows the failed note', (tester) async {
    final controller = NeoAssistantController(
      onSend: (_, _) async => throw StateError('offline'),
    )..show();
    await tester.pumpWidget(_app(controller));
    await controller.send('hi');
    await tester.pump();
    expect(find.text('Something went wrong.'), findsOneWidget);
    expect(controller.mood, NeoAssistantMood.blocked);
  });

  test('a reply while closed marks the chat unread', () async {
    final controller = NeoAssistantController(
      onSend: (assistant, _) async => assistant.reply(
        NeoAssistantMessage(role: NeoAssistantRole.assistant, text: 'ok'),
      ),
    );
    await controller.send('hi');
    expect(controller.unread, isTrue);
    controller.show();
    expect(controller.unread, isFalse);
  });
}
