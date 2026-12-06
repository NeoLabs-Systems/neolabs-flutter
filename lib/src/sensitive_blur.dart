import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// Blurs sensitive UI details (such as email addresses, IP addresses, or
/// server URLs) until the pointer hovers over the widget, a descendant receives
/// focus (e.g. an email text field), or the user taps it on touch devices.
class NeoSensitiveBlur extends StatefulWidget {
  const NeoSensitiveBlur({
    super.key,
    required this.child,
    this.enabled = true,
    this.sigma = 5.0,
    this.duration = const Duration(milliseconds: 160),
    this.revealOnTap = true,
    this.revealOnFocus = true,
  });

  final Widget child;
  final bool enabled;
  final double sigma;
  final Duration duration;
  final bool revealOnTap;
  final bool revealOnFocus;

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

    Widget content = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: _revealed ? 0.0 : widget.sigma),
      duration: widget.duration,
      curve: Curves.easeOut,
      builder: (context, sigma, child) {
        if (sigma <= 0.05) return child!;
        return ImageFiltered(
          imageFilter: ImageFilter.blur(
            sigmaX: sigma,
            sigmaY: sigma,
            tileMode: TileMode.decal,
          ),
          child: child,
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
