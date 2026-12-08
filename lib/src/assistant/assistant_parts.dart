import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../palette.dart';
import '../theme.dart';
import 'assistant_elements.dart';
import 'assistant_model.dart';

/// Chat building blocks shared by NeoLabs apps (from NeoAgent's chat).

/// A message bubble. Assistant bubbles carry an [avatar] on the left and a
/// sharp top-left corner; user bubbles a sharp top-right corner.
class NeoChatBubble extends StatelessWidget {
  const NeoChatBubble({
    super.key,
    required this.isUser,
    required this.child,
    this.avatar,
    this.time,
    this.maxWidth = 672,
  });

  final bool isUser;
  final Widget child;
  final Widget? avatar;
  final String? time;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final onUser = dark ? p.bgPrimary : Colors.white;
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        gradient: isUser
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  p.accentAlt,
                  Color.lerp(p.accentAlt, p.accent, 0.28)!,
                ],
              )
            : null,
        color: isUser ? null : p.bgCard,
        border: isUser ? null : Border.all(color: p.border),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(isUser ? 21 : 8),
          topRight: Radius.circular(isUser ? 8 : 21),
          bottomLeft: const Radius.circular(21),
          bottomRight: const Radius.circular(21),
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          color: isUser ? onUser : p.textPrimary,
          fontSize: 14.5,
          height: 1.55,
        ),
        child: Column(
          crossAxisAlignment: isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: <Widget>[
            child,
            if (time != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                time!,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.2,
                  color: isUser ? onUser.withValues(alpha: 0.75) : p.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: FractionallySizedBox(
          widthFactor: 0.85,
          alignment: Alignment.centerRight,
          child: Align(alignment: Alignment.centerRight, child: bubble),
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (avatar != null) ...<Widget>[avatar!, const SizedBox(width: 10)],
        Flexible(child: bubble),
      ],
    );
  }
}

/// Three bobbing dots beside the avatar while an answer is on its way.
class NeoTypingBubble extends StatefulWidget {
  const NeoTypingBubble({super.key, this.avatar, this.semanticLabel});

  final Widget? avatar;
  final String? semanticLabel;

  @override
  State<NeoTypingBubble> createState() => _NeoTypingBubbleState();
}

class _NeoTypingBubbleState extends State<NeoTypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      label: widget.semanticLabel,
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (widget.avatar != null) ...<Widget>[
            widget.avatar!,
            const SizedBox(width: 10),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: p.bgCard,
              borderRadius: BorderRadius.circular(NeoRadius.card),
              border: Border.all(color: p.border),
            ),
            child: AnimatedBuilder(
              animation: _loop,
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (var i = 0; i < 3; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 6),
                    _dot(p, reduce ? 0.5 : _phase(i)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _phase(int i) {
    final t = (_loop.value - i * 0.125) % 1.0;
    // Up and back down in the first 80% of the loop, rest after.
    if (t > 0.8) return 0;
    final half = t / 0.8;
    return half < 0.5 ? half * 2 : (1 - half) * 2;
  }

  Widget _dot(NeoLabsPalette p, double lift) => Transform.translate(
    offset: Offset(0, -6 * lift),
    child: Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: p.textSecondary.withValues(alpha: 0.45 + 0.5 * lift),
        shape: BoxShape.circle,
      ),
    ),
  );
}

/// A rounded status label with a glowing dot.
class NeoStatusPill extends StatelessWidget {
  const NeoStatusPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(NeoRadius.pill),
        gradient: LinearGradient(
          colors: <Color>[
            color.withValues(alpha: 0.18),
            color.withValues(alpha: 0.07),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.26)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: <BoxShadow>[
                BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 6),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

Color neoStepColor(NeoLabsPalette p, NeoAssistantStepStatus status) =>
    switch (status) {
      NeoAssistantStepStatus.done => p.success,
      NeoAssistantStepStatus.running => p.info,
      NeoAssistantStepStatus.needsApproval => p.warning,
      NeoAssistantStepStatus.failed => p.danger,
    };

/// "▸ 2 steps" that opens a small timeline of what the assistant did.
class NeoRunSteps extends StatefulWidget {
  const NeoRunSteps({
    super.key,
    required this.steps,
    required this.label,
    this.initiallyOpen = false,
  });

  final List<NeoAssistantStep> steps;
  final String label;
  final bool initiallyOpen;

  @override
  State<NeoRunSteps> createState() => _NeoRunStepsState();
}

class _NeoRunStepsState extends State<NeoRunSteps> {
  late bool _open = widget.initiallyOpen;

  @override
  void didUpdateWidget(NeoRunSteps old) {
    super.didUpdateWidget(old);
    if (old.initiallyOpen != widget.initiallyOpen) {
      _open = widget.initiallyOpen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AnimatedRotation(
                  turns: _open ? 0.25 : 0,
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: p.textSecondary,
                  ),
                ),
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topLeft,
          child: _open
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.bgPrimary.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(NeoRadius.card),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      children: <Widget>[
                        for (var i = 0; i < widget.steps.length; i++)
                          _StepRow(
                            step: widget.steps[i],
                            last: i == widget.steps.length - 1,
                          ),
                      ],
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.last});

  final NeoAssistantStep step;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final color = neoStepColor(p, step.status);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Column(
            children: <Widget>[
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.15),
                ),
                child: Icon(
                  step.icon ?? Icons.check_rounded,
                  size: 14,
                  color: color,
                ),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: p.borderLight,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            step.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      NeoStatusPill(label: step.statusLabel, color: color),
                    ],
                  ),
                  if (step.lane != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        step.lane!,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                  if (step.summary != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        step.summary!,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Waiting for your OK: …" with Not now / Allow once.
class NeoApprovalCard extends StatelessWidget {
  const NeoApprovalCard({
    super.key,
    required this.lead,
    required this.action,
    required this.allowLabel,
    required this.denyLabel,
    required this.onAllow,
    required this.onDeny,
    this.rows = const <NeoAssistantFact>[],
    this.danger = false,
  });

  final String lead;
  final String action;

  /// The exact settings the change applies.
  final List<NeoAssistantFact> rows;

  /// A change that cannot be undone: tinted with the danger colour.
  final bool danger;
  final String allowLabel;
  final String denyLabel;
  final VoidCallback onAllow;
  final VoidCallback onDeny;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final tone = danger ? p.danger : p.accent;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(NeoRadius.card),
        border: Border.all(color: tone.withValues(alpha: 0.32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              NeoPulseHalo(
                color: tone,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tone.withValues(alpha: 0.12),
                  ),
                  child: Icon(
                    danger
                        ? Icons.warning_amber_rounded
                        : Icons.security_outlined,
                    size: 14,
                    color: tone,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: '$lead ',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(
                        text: action,
                        style: TextStyle(color: tone),
                      ),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (rows.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: SingleChildScrollView(
                child: Column(
                  children: <Widget>[
                    for (final row in rows)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              flex: 2,
                              child: Text(
                                row.label,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: p.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 3,
                              child: Text(
                                row.value,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: onDeny,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.textPrimary,
                    side: BorderSide(color: p.borderLight),
                    minimumSize: const Size.fromHeight(40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(NeoRadius.control),
                    ),
                  ),
                  child: Text(denyLabel),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: onAllow,
                  style: FilledButton.styleFrom(
                    backgroundColor: tone,
                    foregroundColor: danger ? Colors.white : p.onAccent,
                    minimumSize: const Size.fromHeight(40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(NeoRadius.control),
                    ),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  child: Text(allowLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A soft breathing glow around [child].
class NeoPulseHalo extends StatefulWidget {
  const NeoPulseHalo({super.key, required this.child, required this.color});

  final Widget child;
  final Color color;

  @override
  State<NeoPulseHalo> createState() => _NeoPulseHaloState();
}

class _NeoPulseHaloState extends State<NeoPulseHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: widget.color.withValues(alpha: 0.30 * (1 - _c.value)),
              blurRadius: 6 + 10 * _c.value,
              spreadRadius: 1 + 3 * _c.value,
            ),
          ],
        ),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// A value shown once (an API key) with a copy button.
class NeoSecretField extends StatefulWidget {
  const NeoSecretField({
    super.key,
    required this.value,
    required this.copyLabel,
    required this.copiedLabel,
  });

  final String value;
  final String copyLabel;
  final String copiedLabel;

  @override
  State<NeoSecretField> createState() => _NeoSecretFieldState();
}

class _NeoSecretFieldState extends State<NeoSecretField> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: p.bgPrimary,
        borderRadius: BorderRadius.circular(NeoRadius.control),
        border: Border.all(color: p.borderLight),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              widget.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: kNeoFontMono,
                fontSize: 12,
                color: p.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: widget.value));
              if (mounted) setState(() => _copied = true);
            },
            icon: Icon(
              _copied ? Icons.check_rounded : Icons.copy_rounded,
              size: 14,
            ),
            label: Text(_copied ? widget.copiedLabel : widget.copyLabel),
            style: OutlinedButton.styleFrom(
              foregroundColor: p.textPrimary,
              backgroundColor: p.bgCard,
              side: BorderSide(color: p.borderLight),
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              textStyle: const TextStyle(fontSize: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(NeoRadius.tag),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A button inside an assistant message.
class NeoAssistantActionButton extends StatelessWidget {
  const NeoAssistantActionButton({super.key, required this.action});

  final NeoAssistantAction action;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(NeoRadius.control),
    );
    final icon = action.icon == null ? null : Icon(action.icon, size: 15);
    if (action.primary) {
      return FilledButton.icon(
        onPressed: action.onPressed,
        icon: icon,
        label: Text(action.label),
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          minimumSize: const Size(0, 38),
          shape: shape,
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: action.onPressed,
      icon: icon,
      label: Text(action.label),
      style: OutlinedButton.styleFrom(
        foregroundColor: p.textPrimary,
        side: BorderSide(color: p.borderLight),
        minimumSize: const Size(0, 38),
        shape: shape,
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// A starter card on the empty chat (icon, prompt, caption).
class NeoStarterCard extends StatefulWidget {
  const NeoStarterCard({super.key, required this.starter, required this.onTap});

  final NeoAssistantStarter starter;
  final VoidCallback onTap;

  @override
  State<NeoStarterCard> createState() => _NeoStarterCardState();
}

class _NeoStarterCardState extends State<NeoStarterCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final radius = BorderRadius.circular(NeoRadius.card);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: _hover ? p.bgTertiary : p.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: _hover ? p.borderLight : p.border),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 15, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(widget.starter.icon, size: 18, color: p.accentAlt),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        widget.starter.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.starter.caption,
                        style: TextStyle(fontSize: 11.5, color: p.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Date eyebrow, big greeting and a short intro, as on NeoAgent's empty chat.
class NeoGreetingHeader extends StatelessWidget {
  const NeoGreetingHeader({
    super.key,
    required this.eyebrow,
    required this.greeting,
    required this.intro,
    this.compact = false,
  });

  final String eyebrow;
  final String greeting;
  final String intro;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          eyebrow.toUpperCase(),
          style: TextStyle(
            fontFamily: kNeoFontMono,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.8,
            color: p.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          greeting,
          style: TextStyle(
            fontSize: compact ? 24 : 32,
            fontWeight: FontWeight.w700,
            height: 1.08,
            letterSpacing: -0.8,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          intro,
          style: TextStyle(fontSize: 13.5, height: 1.5, color: p.textSecondary),
        ),
      ],
    );
  }
}

/// NeoAgent's composer: one rounded box with optional attach and dictate
/// buttons and the gold send button, plus a status line underneath.
class NeoChatComposer extends StatefulWidget {
  const NeoChatComposer({
    super.key,
    required this.onSend,
    required this.placeholder,
    required this.messageLabel,
    required this.sendLabel,
    required this.statusLine,
    this.sendHint,
    this.busy = false,
    this.onAttach,
    this.attachLabel,
    this.onDictate,
    this.dictateLabel,
    this.trailingStatus,
    this.autofocus = false,
  });

  final ValueChanged<String> onSend;
  final String placeholder;
  final String messageLabel;
  final String sendLabel;
  final String statusLine;
  final String? sendHint;
  final bool busy;
  final VoidCallback? onAttach;
  final String? attachLabel;
  final VoidCallback? onDictate;
  final String? dictateLabel;

  /// Right end of the status line, such as a model chip.
  final Widget? trailingStatus;
  final bool autofocus;

  @override
  State<NeoChatComposer> createState() => _NeoChatComposerState();
}

class _NeoChatComposerState extends State<NeoChatComposer> {
  final TextEditingController _text = TextEditingController();
  late final FocusNode _focus = FocusNode(onKeyEvent: _onKey);

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _canSend => !widget.busy && _text.text.trim().isNotEmpty;

  void _submit() {
    if (!_canSend) return;
    widget.onSend(_text.text);
    _text.clear();
    _focus.requestFocus();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey != LogicalKeyboardKey.enter &&
        event.logicalKey != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    // Enter sends; Shift+Enter keeps a new line.
    if (HardwareKeyboard.instance.isShiftPressed) return KeyEventResult.ignored;
    _submit();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final mono = TextStyle(
      fontFamily: kNeoFontMono,
      fontSize: 11.5,
      color: p.textMuted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: p.bgCard,
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: p.borderLight),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              if (widget.onAttach != null) ...<Widget>[
                _iconButton(
                  p,
                  Icons.attach_file_rounded,
                  widget.attachLabel,
                  widget.onAttach,
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: TextField(
                  controller: _text,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  minLines: 1,
                  maxLines: 6,
                  textInputAction: TextInputAction.newline,
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.4,
                    color: p.textPrimary,
                  ),
                  cursorColor: p.accent,
                  decoration: InputDecoration(
                    hintText: widget.placeholder,
                    hintStyle: TextStyle(color: p.textMuted),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 10,
                    ),
                    semanticCounterText: widget.messageLabel,
                  ),
                ),
              ),
              if (widget.onDictate != null) ...<Widget>[
                const SizedBox(width: 6),
                _iconButton(
                  p,
                  Icons.mic_none_rounded,
                  widget.dictateLabel,
                  widget.onDictate,
                ),
              ],
              const SizedBox(width: 6),
              Tooltip(
                message: widget.sendLabel,
                child: Semantics(
                  button: true,
                  label: widget.sendLabel,
                  child: Material(
                    color: _canSend
                        ? p.accent
                        : p.bgTertiary.withValues(alpha: 0.52),
                    borderRadius: BorderRadius.circular(11),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(11),
                      onTap: _canSend ? _submit : null,
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          Icons.north_east_rounded,
                          size: 19,
                          color: _canSend ? p.onAccent : p.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: widget.busy ? p.success : p.textMuted,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.statusLine,
                style: mono,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (widget.sendHint != null) ...<Widget>[
              const SizedBox(width: 8),
              Text(widget.sendHint!, style: mono),
            ],
            if (widget.trailingStatus != null) ...<Widget>[
              const SizedBox(width: 8),
              widget.trailingStatus!,
            ],
          ],
        ),
      ],
    );
  }

  Widget _iconButton(
    NeoLabsPalette p,
    IconData icon,
    String? label,
    VoidCallback? onTap,
  ) {
    return IconButton(
      tooltip: label,
      onPressed: onTap,
      icon: Icon(icon, size: 19),
      color: p.textSecondary,
      style: IconButton.styleFrom(
        fixedSize: const Size(40, 40),
        minimumSize: const Size(40, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
    );
  }
}
