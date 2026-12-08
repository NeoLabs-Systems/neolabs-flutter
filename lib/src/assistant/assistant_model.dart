import 'package:flutter/widgets.dart';

import 'assistant_elements.dart';

/// What the assistant's avatar shows. Apps map it onto their own mascot.
enum NeoAssistantMood { idle, look, thinking, waiting, done, blocked }

enum NeoAssistantRole { user, assistant }

enum NeoAssistantStepStatus { done, running, needsApproval, failed }

/// One thing the assistant read or changed while answering.
@immutable
class NeoAssistantStep {
  const NeoAssistantStep({
    required this.title,
    required this.status,
    required this.statusLabel,
    this.lane,
    this.summary,
    this.icon,
  });

  final String title;
  final NeoAssistantStepStatus status;

  /// Short status word shown in the pill ("Done", "Needs OK").
  final String statusLabel;

  /// Small caps line under the title ("APP · READ").
  final String? lane;
  final String? summary;
  final IconData? icon;
}

/// A button inside an assistant message ("Connect Groq", "Open API keys").
@immutable
class NeoAssistantAction {
  const NeoAssistantAction({
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final bool primary;
  final IconData? icon;
}

/// A change the assistant wants to make and that waits for the user's OK.
@immutable
class NeoAssistantApproval {
  const NeoAssistantApproval({
    required this.action,
    required this.onAllow,
    this.onDeny,
    this.rows = const <NeoAssistantFact>[],
    this.danger = false,
  });

  /// What will happen, in a few words ("create key “Cursor”").
  final String action;

  /// The exact settings that will be applied.
  final List<NeoAssistantFact> rows;

  /// Marks a change that cannot be undone (a deletion).
  final bool danger;
  final Future<void> Function() onAllow;
  final Future<void> Function()? onDeny;
}

@immutable
class NeoAssistantMessage {
  NeoAssistantMessage({
    required this.role,
    required this.text,
    DateTime? time,
    this.steps = const <NeoAssistantStep>[],
    this.actions = const <NeoAssistantAction>[],
    this.secret,
    this.error = false,
    this.elements = const <NeoAssistantElement>[],
    this.interactive = false,
  }) : time = time ?? DateTime.now();

  final NeoAssistantRole role;
  final String text;
  final DateTime time;
  final List<NeoAssistantStep> steps;
  final List<NeoAssistantAction> actions;

  /// A value shown once with a copy button, such as a new API key.
  final String? secret;

  /// The answer failed; shown as a tinted note instead of a bubble.
  final bool error;

  /// Tool results shown below the text (tables, charts, choices, …).
  final List<NeoAssistantElement> elements;

  /// Its choices and forms still take an answer (it is the latest message).
  final bool interactive;

  bool get isUser => role == NeoAssistantRole.user;
}

/// A starter card on the empty chat.
@immutable
class NeoAssistantStarter {
  const NeoAssistantStarter({
    required this.icon,
    required this.title,
    required this.caption,
    String? prompt,
  }) : prompt = prompt ?? title;

  final IconData icon;
  final String title;
  final String caption;

  /// What is sent when the card is picked.
  final String prompt;
}

/// All text the assistant shows. Apps pass their own localized strings.
@immutable
class NeoAssistantStrings {
  const NeoAssistantStrings({
    required this.title,
    required this.eyebrow,
    required this.greeting,
    required this.intro,
    required this.placeholder,
    required this.statusLine,
    required this.launcherTooltip,
    required this.closeLabel,
    required this.newChat,
    required this.thinking,
    required this.stepsCount,
    required this.waitingForOk,
    required this.allowOnce,
    required this.notNow,
    required this.copy,
    required this.copied,
    required this.failed,
    required this.messageLabel,
    required this.sendLabel,
    this.subtitle,
    this.sendHint,
    this.shownOnce = 'Shown once: no longer visible.',
    this.stepDone = 'Done',
    this.stepRunning = 'Running',
    this.stepFailed = 'Failed',
    this.stepNeedsOk = 'Needs OK',
    this.approved = 'Approved',
    this.declined = 'Declined',
    this.stopped = 'Stopped.',
    this.limitReached = 'That took too many steps. Ask again in smaller parts.',
  });

  /// Panel title ("Setup help").
  final String title;

  /// Mono text after the title ("/ neorouter").
  final String? subtitle;

  /// Mono line above the greeting ("TUESDAY · DEC 8").
  final String eyebrow;
  final String greeting;
  final String intro;
  final String placeholder;

  /// Mono line under the composer ("reads this app only").
  final String statusLine;

  /// Desktop hint beside the status line ("⌘↵ to send").
  final String? sendHint;
  final String launcherTooltip;
  final String closeLabel;
  final String newChat;
  final String thinking;
  final String Function(int count) stepsCount;
  final String waitingForOk;
  final String allowOnce;
  final String notNow;
  final String copy;
  final String copied;
  final String failed;
  final String messageLabel;
  final String sendLabel;

  /// Shown instead of a secret that was already delivered.
  final String shownOnce;
  final String stepDone;
  final String stepRunning;
  final String stepFailed;
  final String stepNeedsOk;
  final String approved;
  final String declined;
  final String stopped;
  final String limitReached;
}

/// Holds one assistant conversation. The app answers in [onSend] by calling
/// [reply], [ask] or [fail]; the widgets only read this.
class NeoAssistantController extends ChangeNotifier {
  NeoAssistantController({required this.onSend, this.onNewChat});

  /// Called with each user message; finish when the answer is in.
  final Future<void> Function(NeoAssistantController assistant, String text)
  onSend;

  /// Called when the user starts a new chat (to forget it server-side).
  final Future<void> Function()? onNewChat;

  final List<NeoAssistantMessage> _messages = <NeoAssistantMessage>[];
  List<NeoAssistantMessage> get messages =>
      List<NeoAssistantMessage>.unmodifiable(_messages);

  bool _open = false;
  bool get isOpen => _open;

  bool _thinking = false;
  bool get thinking => _thinking;

  bool _unread = false;
  bool get unread => _unread;

  NeoAssistantApproval? _approval;
  NeoAssistantApproval? get approval => _approval;

  bool _hover = false;
  int _generation = 0;

  NeoAssistantMood get mood {
    if (_messages.isNotEmpty && _messages.last.error) {
      return NeoAssistantMood.blocked;
    }
    if (_approval != null || _unread) return NeoAssistantMood.waiting;
    if (_thinking) return NeoAssistantMood.thinking;
    if (_hover || _open) return NeoAssistantMood.look;
    return NeoAssistantMood.idle;
  }

  void show() => _set(() {
    _open = true;
    _unread = false;
  });

  void hide() => _set(() => _open = false);

  void toggle() => _open ? hide() : show();

  set hovering(bool value) {
    if (_hover != value) _set(() => _hover = value);
  }

  /// Clears the conversation; an answer still on its way is dropped.
  void newChat() {
    _set(() {
      _generation++;
      _messages.clear();
      _approval = null;
      _thinking = false;
    });
    onNewChat?.call();
  }

  /// Replaces the whole conversation with one the server holds.
  void sync({
    required List<NeoAssistantMessage> messages,
    required bool thinking,
    NeoAssistantApproval? approval,
  }) => _set(() {
    final grew =
        messages.length > _messages.length ||
        (approval != null && _approval == null);
    _messages
      ..clear()
      ..addAll(messages);
    _thinking = thinking;
    _approval = approval;
    if (grew && !_open) _unread = true;
  });

  Future<void> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _thinking) return;
    final generation = _generation;
    _set(() {
      _messages.add(
        NeoAssistantMessage(role: NeoAssistantRole.user, text: trimmed),
      );
      _approval = null;
      _thinking = true;
    });
    try {
      await onSend(this, trimmed);
    } catch (_) {
      if (generation == _generation) fail();
    } finally {
      if (generation == _generation) {
        _set(() {
          _thinking = false;
          if (!_open) _unread = true;
        });
      }
    }
  }

  void reply(NeoAssistantMessage message) => _set(() {
    _messages.add(message);
    if (!_open && !_thinking) _unread = true;
  });

  /// Adds an error note; [text] defaults to the strings' failed line.
  void fail([String text = '']) => _set(
    () => _messages.add(
      NeoAssistantMessage(
        role: NeoAssistantRole.assistant,
        text: text,
        error: true,
      ),
    ),
  );

  void ask(NeoAssistantApproval approval) => _set(() => _approval = approval);

  Future<void> resolve({required bool allow}) async {
    final pending = _approval;
    if (pending == null) return;
    _set(() => _approval = null);
    if (allow) {
      await pending.onAllow();
    } else {
      await pending.onDeny?.call();
    }
  }

  void _set(VoidCallback change) {
    change();
    notifyListeners();
  }
}
