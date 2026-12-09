import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// Blurs sensitive UI details (such as email addresses, IP addresses, or
/// server URLs) until the pointer hovers over the widget, a descendant receives
/// focus (e.g. an email text field), or the user taps it on touch devices.
///
/// Wrap plain content in the default constructor. Wrap a text field in
/// [NeoSensitiveBlur.field]: its outline and label stay sharp and only what is
/// typed inside is blurred.
class NeoSensitiveBlur extends StatefulWidget {
  const NeoSensitiveBlur({
    super.key,
    required this.child,
    this.enabled = true,
    this.sigma = 4.0,
    this.duration = const Duration(milliseconds: 160),
    this.revealOnTap = true,
    this.revealOnFocus = true,
  }) : fieldInset = null;

  /// Blurs the inside of a text field: everything within [inset] of the
  /// field's edges, so the outline and a floating label on it stay sharp.
  /// Helper or counter text under the field would be blurred too; give such a
  /// field its helper outside this widget.
  const NeoSensitiveBlur.field({
    super.key,
    required this.child,
    this.enabled = true,
    this.sigma = 4.0,
    this.duration = const Duration(milliseconds: 160),
    this.revealOnTap = true,
    this.revealOnFocus = true,
    EdgeInsets inset = const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
  }) : fieldInset = inset;

  final Widget child;
  final bool enabled;
  final double sigma;
  final Duration duration;
  final bool revealOnTap;
  final bool revealOnFocus;

  /// Set for [NeoSensitiveBlur.field]: how far in from the edges the blur
  /// starts.
  final EdgeInsets? fieldInset;

  @override
  State<NeoSensitiveBlur> createState() => _NeoSensitiveBlurState();
}

class _NeoSensitiveBlurState extends State<NeoSensitiveBlur> {
  bool _hovered = false;
  bool _tapped = false;
  bool _focused = false;

  bool get _revealed => _hovered || _tapped || _focused;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    final fieldInset = widget.fieldInset;
    Widget content = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: _revealed ? 0.0 : 1.0),
      duration: widget.duration,
      curve: Curves.easeOut,
      builder: (context, hidden, child) {
        if (hidden <= 0.01) return child!;
        final blur = ImageFilter.blur(
          sigmaX: widget.sigma * hidden,
          sigmaY: widget.sigma * hidden,
          tileMode: TileMode.decal,
        );
        if (fieldInset == null) {
          return ImageFiltered(imageFilter: blur, child: child);
        }
        // A field: blur what is behind a pane set in from its edges, so the
        // text blurs while the outline and label around it stay sharp.
        return Stack(
          children: <Widget>[
            child!,
            Positioned.fill(
              child: IgnorePointer(
                child: Padding(
                  padding: fieldInset,
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: blur,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      child: widget.child,
    );

    if (widget.revealOnTap) {
      content = GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => setState(() => _tapped = !_tapped),
        child: content,
      );
    }

    if (widget.revealOnFocus) {
      content = Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (hasFocus) {
          if (_focused != hasFocus) {
            setState(() => _focused = hasFocus);
          }
        },
        child: content,
      );
    }

    return MouseRegion(
      onEnter: (_) {
        if (!_hovered) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: content,
    );
  }
}
