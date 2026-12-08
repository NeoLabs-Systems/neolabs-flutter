import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../palette.dart';
import '../theme.dart';
import 'assistant_elements.dart';
import 'assistant_model.dart';
import 'assistant_parts.dart';

/// Draws the assistant's face. Apps pass their mascot; [animate] is false for
/// older messages so only the newest face moves.
typedef NeoAssistantAvatarBuilder =
    Widget Function(
      BuildContext context,
      NeoAssistantMood mood,
      double size, {
      bool animate,
    });

/// Renders an assistant message's text (for example as markdown).
typedef NeoAssistantTextBuilder =
    Widget Function(BuildContext context, String text);

String _defaultTime(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

/// Puts the assistant over [child]: a launcher in the bottom-right corner that
/// opens a chat panel (a full-screen sheet on phones). With [enabled] false it
/// shows [child] only, so apps can ship the widget switched off.
class NeoAssistantHost extends StatelessWidget {
  const NeoAssistantHost({
    super.key,
    required this.child,
    required this.controller,
    required this.strings,
    required this.avatarBuilder,
    this.starters = const <NeoAssistantStarter>[],
    this.textBuilder,
    this.timeFormatter = _defaultTime,
    this.trailingStatus,
    this.enabled = true,
    this.onLink,
  });

  final Widget child;
  final NeoAssistantController controller;
  final NeoAssistantStrings strings;
  final NeoAssistantAvatarBuilder avatarBuilder;
  final List<NeoAssistantStarter> starters;
  final NeoAssistantTextBuilder? textBuilder;
  final String Function(DateTime time) timeFormatter;
  final Widget? trailingStatus;
  final bool enabled;

  /// Opens an in-app destination from a link element.
  final ValueChanged<String>? onLink;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < NeoBreakpoints.mobile;
        return ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final open = controller.isOpen;
            final panel = NeoAssistantPanel(
              controller: controller,
              strings: strings,
              avatarBuilder: avatarBuilder,
              starters: starters,
              textBuilder: textBuilder,
              timeFormatter: timeFormatter,
              trailingStatus: trailingStatus,
              fullScreen: narrow,
              onLink: onLink,
            );
            final inset = narrow ? 16.0 : 24.0;
            final launcherSize = narrow ? 48.0 : 60.0;
            return Stack(
              children: <Widget>[
                Positioned.fill(child: child),
                if (narrow)
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: !open,
                      child: _Reveal(
                        open: open,
                        fromBottom: true,
                        child: panel,
                      ),
                    ),
                  )
                else
                  Positioned(
                    right: inset,
                    bottom: inset,
                    width: math.min(424, box.maxWidth - 2 * inset),
                    height: math.min(736, box.maxHeight - inset * 2),
                    child: IgnorePointer(
                      ignoring: !open,
                      child: _Reveal(open: open, child: panel),
                    ),
                  ),
                if (!open)
                  Positioned(
                    right: inset,
                    bottom: inset,
                    child: NeoAssistantLauncher(
                      controller: controller,
                      avatarBuilder: avatarBuilder,
                      tooltip: strings.launcherTooltip,
                      size: launcherSize,
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Fades and lifts the panel in from the corner (or slides a sheet up).
class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.open,
    required this.child,
    this.fromBottom = false,
  });

  final bool open;
  final bool fromBottom;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 220);
    return AnimatedOpacity(
      opacity: open ? 1 : 0,
      duration: duration,
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: open ? Offset.zero : Offset(0, fromBottom ? 0.06 : 0.03),
        duration: duration,
        curve: const Cubic(0.2, 0.8, 0.2, 1),
        child: AnimatedScale(
          scale: open || fromBottom ? 1 : 0.98,
          alignment: Alignment.bottomRight,
          duration: duration,
          curve: const Cubic(0.2, 0.8, 0.2, 1),
          child: ExcludeFocus(
            excluding: !open,
            child: Visibility(
              visible: open,
              maintainState: true,
              maintainAnimation: true,
              maintainSize: true,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The corner button: the app's mascot, whose mood shows the state (looks up
/// on hover, rim and dot for a new reply, thinking while it answers).
class NeoAssistantLauncher extends StatelessWidget {
  const NeoAssistantLauncher({
    super.key,
    required this.controller,
    required this.avatarBuilder,
    required this.tooltip,
    this.size = 60,
  });

  final NeoAssistantController controller;
  final NeoAssistantAvatarBuilder avatarBuilder;
  final String tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final lifted =
            controller.mood == NeoAssistantMood.look && !controller.isOpen;
        return Tooltip(
          message: tooltip,
          child: Semantics(
            button: true,
            label: tooltip,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => controller.hovering = true,
              onExit: (_) => controller.hovering = false,
              child: GestureDetector(
                onTap: controller.toggle,
                child: AnimatedSlide(
                  offset: Offset(0, lifted ? -0.04 : 0),
                  duration: const Duration(milliseconds: 160),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(size * 0.33),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: dark ? 0.45 : 0.22,
                              ),
                              blurRadius: 22,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: avatarBuilder(context, controller.mood, size),
                      ),
                      if (controller.unread)
                        Positioned(
                          top: -3,
                          right: -3,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: p.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: p.bgPrimary, width: 3),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The chat itself: header, greeting or messages, approval and composer.
class NeoAssistantPanel extends StatefulWidget {
  const NeoAssistantPanel({
    super.key,
    required this.controller,
    required this.strings,
    required this.avatarBuilder,
    this.starters = const <NeoAssistantStarter>[],
    this.textBuilder,
    this.timeFormatter = _defaultTime,
    this.trailingStatus,
    this.fullScreen = false,
    this.onLink,
  });

  final NeoAssistantController controller;
  final NeoAssistantStrings strings;
  final NeoAssistantAvatarBuilder avatarBuilder;
  final List<NeoAssistantStarter> starters;
  final NeoAssistantTextBuilder? textBuilder;
  final String Function(DateTime time) timeFormatter;
  final Widget? trailingStatus;
  final bool fullScreen;

  /// Opens an in-app destination from a link element.
  final ValueChanged<String>? onLink;

  @override
  State<NeoAssistantPanel> createState() => _NeoAssistantPanelState();
}

class _NeoAssistantPanelState extends State<NeoAssistantPanel> {
  final ScrollController _scroll = ScrollController();
  int _seen = 0;
  bool _wasThinking = false;

  NeoAssistantController get c => widget.controller;
  NeoAssistantStrings get s => widget.strings;

  @override
  void initState() {
    super.initState();
    c.addListener(_follow);
  }

  @override
  void didUpdateWidget(NeoAssistantPanel old) {
    super.didUpdateWidget(old);
    if (old.controller != c) {
      old.controller.removeListener(_follow);
      c.addListener(_follow);
    }
  }

  @override
  void dispose() {
    c.removeListener(_follow);
    _scroll.dispose();
    super.dispose();
  }

  /// Scrolls to the newest message when one arrives.
  void _follow() {
    final count = c.messages.length;
    final changed = count != _seen || c.thinking != _wasThinking;
    _seen = count;
    _wasThinking = c.thinking;
    if (!changed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      // The list is reversed, so offset 0 is the newest message.
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final radius = BorderRadius.circular(
      widget.fullScreen ? 0 : NeoRadius.panel,
    );
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): c.hide,
      },
      child: FocusScope(
        child: Semantics(
          container: true,
          label: s.title,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: widget.fullScreen
                  ? null
                  : <BoxShadow>[
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: Theme.of(context).brightness == Brightness.dark
                              ? 0.5
                              : 0.18,
                        ),
                        blurRadius: 64,
                        offset: const Offset(0, 24),
                      ),
                    ],
            ),
            child: Material(
              color: p.bgPrimary,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: widget.fullScreen
                    ? BorderSide.none
                    : BorderSide(color: p.borderLight),
              ),
              child: SafeArea(
                top: widget.fullScreen,
                bottom: widget.fullScreen,
                left: false,
                right: false,
                child: ListenableBuilder(
                  listenable: c,
                  builder: (context, _) => Column(
                    children: <Widget>[
                      _header(p),
                      Expanded(child: _body(p)),
                      _dock(p),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(NeoLabsPalette p) {
    final button = (IconData icon, String label, VoidCallback onTap) =>
        IconButton(
          tooltip: label,
          onPressed: onTap,
          icon: Icon(icon, size: 18),
          color: p.textSecondary,
          style: IconButton.styleFrom(
            minimumSize: Size.square(widget.fullScreen ? 44 : 36),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NeoRadius.control),
            ),
          ),
        );
    return Container(
      height: 58,
      padding: const EdgeInsets.only(left: 16, right: 8),
      decoration: BoxDecoration(
        color: p.bgSecondary,
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: Row(
        children: <Widget>[
          widget.avatarBuilder(context, c.mood, 28),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(
                    text: s.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  if (s.subtitle != null)
                    TextSpan(
                      text: '  ${s.subtitle}',
                      style: TextStyle(
                        fontFamily: kNeoFontMono,
                        fontSize: 11,
                        color: p.textMuted,
                      ),
                    ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (c.messages.isNotEmpty)
            button(Icons.edit_square, s.newChat, c.newChat),
          button(Icons.close_rounded, s.closeLabel, c.hide),
        ],
      ),
    );
  }

  Widget _avatar(NeoAssistantMood mood, {bool animate = true}) =>
      widget.avatarBuilder(context, mood, 28, animate: animate);

  Widget _body(NeoLabsPalette p) {
    final messages = c.messages;
    if (messages.isEmpty && !c.thinking) {
      return ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(20, 24, 16, 16),
        children: <Widget>[
          NeoGreetingHeader(
            eyebrow: s.eyebrow,
            greeting: s.greeting,
            intro: s.intro,
            compact: true,
          ),
          const SizedBox(height: 22),
          for (final starter in widget.starters)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: NeoStarterCard(
                starter: starter,
                onTap: () => c.send(starter.prompt),
              ),
            ),
        ],
      );
    }
    final lastAssistant = messages.lastIndexWhere((m) => !m.isUser);
    final total = messages.length + (c.thinking ? 1 : 0);
    // Reversed so the newest message stays in view as answers grow.
    return ListView.separated(
      controller: _scroll,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      itemCount: total,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, position) {
        final index = total - 1 - position;
        if (index == messages.length) {
          return NeoTypingBubble(
            avatar: _avatar(NeoAssistantMood.thinking),
            semanticLabel: s.thinking,
          );
        }
        final message = messages[index];
        if (message.isUser) {
          return NeoChatBubble(
            isUser: true,
            time: widget.timeFormatter(message.time),
            child: Text(message.text),
          );
        }
        final newest = index == lastAssistant;
        if (message.error) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _avatar(
                newest ? NeoAssistantMood.blocked : NeoAssistantMood.idle,
                animate: newest,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _errorNote(
                  p,
                  message.text.isEmpty ? s.failed : message.text,
                ),
              ),
            ],
          );
        }
        final text =
            widget.textBuilder?.call(context, message.text) ??
            Text(message.text);
        return NeoChatBubble(
          isUser: false,
          avatar: _avatar(
            newest && c.approval != null
                ? NeoAssistantMood.waiting
                : NeoAssistantMood.idle,
            animate: newest,
          ),
          time: widget.timeFormatter(message.time),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              text,
              if (message.steps.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                NeoRunSteps(
                  steps: message.steps,
                  label: s.stepsCount(message.steps.length),
                  initiallyOpen: newest && c.approval != null,
                ),
              ],
              if (message.secret != null) ...<Widget>[
                const SizedBox(height: 10),
                NeoSecretField(
                  value: message.secret!,
                  copyLabel: s.copy,
                  copiedLabel: s.copied,
                ),
              ],
              for (final element in message.elements) ...<Widget>[
                const SizedBox(height: 10),
                NeoAssistantElementView(
                  element: element,
                  copyLabel: s.copy,
                  copiedLabel: s.copied,
                  shownOnceLabel: s.shownOnce,
                  sendLabel: s.sendLabel,
                  onChoose: message.interactive && !c.thinking ? c.send : null,
                  onLink: widget.onLink,
                ),
              ],
              if (message.actions.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final action in message.actions)
                      NeoAssistantActionButton(action: action),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _errorNote(NeoLabsPalette p, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: p.danger.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: p.danger.withValues(alpha: 0.32)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(Icons.error_outline_rounded, size: 16, color: p.danger),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, height: 1.5, color: p.textPrimary),
          ),
        ),
      ],
    ),
  );

  Widget _dock(NeoLabsPalette p) {
    final approval = c.approval;
    return Container(
      padding: EdgeInsets.fromLTRB(14, 12, 14, widget.fullScreen ? 12 : 14),
      decoration: BoxDecoration(
        color: p.bgPrimary.withValues(alpha: 0.92),
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (approval != null) ...<Widget>[
            NeoApprovalCard(
              lead: s.waitingForOk,
              action: approval.action,
              rows: approval.rows,
              danger: approval.danger,
              allowLabel: s.allowOnce,
              denyLabel: s.notNow,
              onAllow: () => c.resolve(allow: true),
              onDeny: () => c.resolve(allow: false),
            ),
            const SizedBox(height: 10),
          ],
          NeoChatComposer(
            onSend: c.send,
            busy: c.thinking,
            placeholder: s.placeholder,
            messageLabel: s.messageLabel,
            sendLabel: s.sendLabel,
            statusLine: s.statusLine,
            sendHint: widget.fullScreen ? null : s.sendHint,
            trailingStatus: widget.trailingStatus,
          ),
        ],
      ),
    );
  }
}
