import 'package:flutter/material.dart';

import 'palette.dart';

/// Responsive settings shell. Apps own the navigation and page contents.
class NeoSettingsLayout extends StatelessWidget {
  const NeoSettingsLayout({
    super.key,
    required this.navigation,
    required this.content,
    required this.showNavigationOnCompact,
    this.railColor,
    this.borderColor,
    this.palette,
    this.breakpoint = 760,
    this.railWidth = 268,
  });

  final Widget navigation;
  final Widget content;
  final bool showNavigationOnCompact;
  final Color? railColor;
  final Color? borderColor;
  final NeoLabsPalette? palette;
  final double breakpoint;
  final double railWidth;

  @override
  Widget build(BuildContext context) {
    final p = palette ?? paletteOf(context);
    final resolvedRail = railColor ?? p.bgSecondary;
    final resolvedBorder = borderColor ?? p.border;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
          return showNavigationOnCompact ? navigation : content;
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: railWidth,
              decoration: BoxDecoration(
                color: resolvedRail,
                border: Border(right: BorderSide(color: resolvedBorder)),
              ),
              child: navigation,
            ),
            Expanded(child: content),
          ],
        );
      },
    );
  }
}
