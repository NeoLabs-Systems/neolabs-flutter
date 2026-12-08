import 'dart:async';

import 'package:flutter/material.dart';

import 'assistant_elements.dart';
import 'assistant_model.dart';

/// The server side of a neolabs-go/agent conversation, as the app's API
/// exposes it. Every method returns the decoded JSON of its route.
abstract class NeoAgentTransport {
  /// The whole conversation: {events, running, pending, seq}.
  Future<Map<String, dynamic>> view();

  /// Events after [after], waiting briefly for new ones (a long poll).
  Future<Map<String, dynamic>> events(int after);

  Future<void> send(String text);
  Future<void> decide(String approvalId, {required bool approve});
  Future<void> reset();
  Future<void> stop();
}

/// Connects a [NeoAssistantController] to a server-side agent: sends what the
/// user types, follows the run's events and rebuilds the chat from them.
///
/// Events (neolabs-go/agent): user, message, tool.start, tool.end, ui,
/// approval, decision, end.
class NeoAgentSession {
  NeoAgentSession({
    required this.transport,
    required this.strings,
    this.onLink,
    this.icons = const <String, IconData>{},
  }) {
    controller = NeoAssistantController(
      onSend: (_, text) => _run(() => transport.send(text)),
      onNewChat: () async {
        _events.clear();
        _seq = 0;
        await transport.reset();
      },
    )..addListener(_onController);
  }

  final NeoAgentTransport transport;

  /// Updated by the app when the locale changes.
  NeoAssistantStrings strings;

  /// Opens an in-app destination named by a link element.
  final ValueChanged<String>? onLink;

  /// Step icons by tool name.
  final Map<String, IconData> icons;

  late final NeoAssistantController controller;

  final List<Map<String, dynamic>> _events = <Map<String, dynamic>>[];
  int _seq = 0;
  Map<String, dynamic>? _pending;
  bool _running = false;
  bool _loading = false;
  bool _following = false;
  bool _wasOpen = false;
  bool _disposed = false;

  /// Loads the stored conversation and follows a run that is still going.
  /// It runs again whenever the panel opens, so a chat from another tab or
  /// device shows up.
  Future<void> load() async {
    if (_loading || _following) return;
    _loading = true;
    try {
      _absorb(await transport.view(), replace: true);
    } catch (_) {
      // Shown as empty; the next open tries again.
    } finally {
      _loading = false;
    }
    if (_running) unawaited(_run(null));
  }

  void _onController() {
    final open = controller.isOpen;
    if (open && !_wasOpen) unawaited(load());
    _wasOpen = open;
  }

  void dispose() {
    _disposed = true;
    controller.dispose();
  }

  /// Starts a request (send or decide), then follows the run until it ends.
  Future<void> _run(Future<void> Function()? start) async {
    if (start != null) {
      await start();
      _running = true;
      _publish();
    }
    if (_following) return;
    _following = true;
    try {
      var failures = 0;
      while (!_disposed) {
        try {
          _absorb(await transport.events(_seq));
          failures = 0;
        } catch (_) {
          if (++failures >= 3) rethrow;
          await Future<void>.delayed(Duration(seconds: failures));
          continue;
        }
        if (!_running) return;
      }
    } finally {
      _following = false;
    }
  }

  void _absorb(Map<String, dynamic> view, {bool replace = false}) {
    if (replace) _events.clear();
    for (final event
        in (view['events'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()) {
      final seq = (event['seq'] as num?)?.toInt() ?? 0;
      if (seq > _seq || replace) _events.add(event);
    }
    _seq = (view['seq'] as num?)?.toInt() ?? _seq;
    _running = view['running'] == true;
    _pending = view['pending'] as Map<String, dynamic>?;
    _publish();
  }

  Future<void> _decide(String id, {required bool approve}) =>
      _run(() => transport.decide(id, approve: approve));

  void _publish() {
    if (_disposed) return;
    final pending = _pending;
    controller.sync(
      messages: _messages(),
      thinking: _running,
      approval: pending == null || _running
          ? null
          : NeoAssistantApproval(
              action: '${pending['title'] ?? ''}',
              rows: (pending['rows'] as List<dynamic>? ?? const <dynamic>[])
                  .whereType<Map<String, dynamic>>()
                  .map(NeoAssistantFact.fromJson)
                  .toList(),
              danger: pending['danger'] == true,
              onAllow: () => _decide('${pending['id']}', approve: true),
              onDeny: () => _decide('${pending['id']}', approve: false),
            ),
    );
  }

  /// Folds the events into chat messages: each user message, then one
  /// assistant message per reply with its steps, text and elements.
  List<NeoAssistantMessage> _messages() {
    final out = <NeoAssistantMessage>[];
    _Turn? turn;
    void close() {
      final t = turn;
      if (t != null && !t.isEmpty) out.add(t.build());
      turn = null;
    }

    _Turn open(DateTime time) => turn ??= _Turn(time);

    for (final event in _events) {
      final type = '${event['type'] ?? ''}';
      final time = DateTime.tryParse('${event['at'] ?? ''}')?.toLocal();
      final text = '${event['text'] ?? ''}';
      switch (type) {
        case 'user':
          close();
          out.add(
            NeoAssistantMessage(
              role: NeoAssistantRole.user,
              text: text,
              time: time,
            ),
          );
        case 'message':
          open(time ?? DateTime.now()).text.add(text);
        case 'tool.start':
          open(time ?? DateTime.now()).step(
            '${event['callId']}',
            NeoAssistantStep(
              title: '${event['label'] ?? event['tool']}',
              status: NeoAssistantStepStatus.running,
              statusLabel: strings.stepRunning,
              icon: icons[event['tool']],
            ),
          );
        case 'tool.end':
          final failed = event['failed'] == true;
          open(time ?? DateTime.now()).step(
            '${event['callId']}',
            NeoAssistantStep(
              title: '${event['label'] ?? event['tool']}',
              status: failed
                  ? NeoAssistantStepStatus.failed
                  : NeoAssistantStepStatus.done,
              statusLabel: failed ? strings.stepFailed : strings.stepDone,
              summary: '${event['summary'] ?? ''}'.isEmpty
                  ? null
                  : '${event['summary']}',
              icon: icons[event['tool']],
            ),
          );
        case 'ui':
          final element = event['element'];
          if (element is Map<String, dynamic> &&
              NeoAssistantElement.known.contains(element['type'])) {
            open(
              time ?? DateTime.now(),
            ).elements.add(NeoAssistantElement.fromJson(element));
          }
        case 'approval':
          final approval =
              event['approval'] as Map<String, dynamic>? ??
              const <String, dynamic>{};
          open(time ?? DateTime.now()).step(
            'approval:${approval['id']}',
            NeoAssistantStep(
              title: '${approval['title'] ?? ''}',
              status: NeoAssistantStepStatus.needsApproval,
              statusLabel: strings.stepNeedsOk,
              icon: Icons.security_outlined,
            ),
          );
        case 'decision':
          // The answer closes the approval step of the open reply.
          final approved = event['outcome'] == 'approved';
          open(time ?? DateTime.now()).resolveApproval(
            approved ? strings.approved : strings.declined,
            approved,
          );
        case 'end':
          final outcome = '${event['outcome'] ?? ''}';
          if (outcome == 'error') {
            close();
            out.add(
              NeoAssistantMessage(
                role: NeoAssistantRole.assistant,
                text: text == 'Stopped.' ? strings.stopped : text,
                time: time,
                error: true,
              ),
            );
          } else if (outcome == 'limit') {
            open(time ?? DateTime.now()).text.add(strings.limitReached);
          }
      }
    }
    close();
    // Only the latest assistant message takes answers to its choices.
    if (!_running && out.isNotEmpty && !out.last.isUser) {
      final last = out.removeLast();
      out.add(last.copyInteractive());
    }
    return out;
  }

  /// Answers a choices or form element of the latest message.
  void choose(String answer) => controller.send(answer);
}

/// One assistant reply being assembled from events.
class _Turn {
  _Turn(this.time);

  final DateTime time;
  final List<String> text = <String>[];
  final List<NeoAssistantElement> elements = <NeoAssistantElement>[];
  final Map<String, NeoAssistantStep> _steps = <String, NeoAssistantStep>{};

  bool get isEmpty => text.isEmpty && elements.isEmpty && _steps.isEmpty;

  void step(String id, NeoAssistantStep step) => _steps[id] = step;

  void resolveApproval(String label, bool approved) {
    for (final entry in _steps.entries.toList().reversed) {
      if (entry.value.status == NeoAssistantStepStatus.needsApproval) {
        _steps[entry.key] = NeoAssistantStep(
          title: entry.value.title,
          status: approved
              ? NeoAssistantStepStatus.done
              : NeoAssistantStepStatus.failed,
          statusLabel: label,
          icon: entry.value.icon,
        );
        return;
      }
    }
  }

  NeoAssistantMessage build() => NeoAssistantMessage(
    role: NeoAssistantRole.assistant,
    text: text.join('\n\n'),
    time: time,
    steps: _steps.values.toList(),
    elements: List<NeoAssistantElement>.of(elements),
  );
}

extension on NeoAssistantMessage {
  NeoAssistantMessage copyInteractive() => NeoAssistantMessage(
    role: role,
    text: text,
    time: time,
    steps: steps,
    actions: actions,
    secret: secret,
    error: error,
    elements: elements,
    interactive: true,
  );
}
