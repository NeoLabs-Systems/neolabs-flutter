import 'package:flutter/material.dart';

import 'palette.dart';
import 'theme.dart';

/// Standard width of the NeoLabs desktop sidebar rail.
const double kNeoSidebarWidth = 276.0;

/// Brand header card placed at the top of a NeoLabs sidebar.
class NeoSidebarBrandCard extends StatelessWidget {
  const NeoSidebarBrandCard({
    super.key,
    required this.logo,
    required this.appName,
    required this.eyebrow,
    this.trailing,
    this.palette,
  });

  final Widget logo;
  final String appName;
  final String eyebrow;
  final Widget? trailing;
  final NeoLabsPalette? palette;

  @override
  Widget build(BuildContext context) {
    final p = palette ?? paletteOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 16, 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(NeoRadius.panel),
          border: Border.all(color: p.border),
          color: p.bgTertiary,
        ),
        child: Row(
          children: <Widget>[
            logo,
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    appName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: kNeoFontSans,
                      package: kNeoFontPackage,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                      letterSpacing: -0.35,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    eyebrow,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: kNeoFontMono,
                      package: kNeoFontPackage,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: p.textMuted,
                      letterSpacing: 1.8,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...<Widget>[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Indented sub-navigation container with a hairline left rail, shown under an
/// expanded sidebar group.
class NeoSidebarSubnav extends StatelessWidget {
  const NeoSidebarSubnav({
    super.key,
    required this.children,
    this.palette,
  });

  final List<Widget> children;
  final NeoLabsPalette? palette;

  @override
  Widget build(BuildContext context) {
    final p = palette ?? paletteOf(context);
    return Container(
      margin: const EdgeInsets.only(left: 16, top: 2, bottom: 6),
      padding: const EdgeInsets.only(left: 10),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: p.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// Bottom account / settings footer card inside a NeoLabs sidebar.
class NeoSidebarAccountCard extends StatelessWidget {
  const NeoSidebarAccountCard({
    super.key,
    required this.name,
    this.subtitle,
    this.active = false,
    this.trailing,
    this.onTap,
    this.palette,
  });

  final String name;
  final String? subtitle;
  final bool active;
  final Widget? trailing;
  final VoidCallback? onTap;
  final NeoLabsPalette? palette;

  String get _initial {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final p = palette ?? paletteOf(context);
    final radius = BorderRadius.circular(NeoRadius.card);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: active ? p.accentMuted : p.bgTertiary,
              borderRadius: radius,
              border: Border.all(
                color: active ? p.accent.withValues(alpha: 0.35) : p.border,
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.accentMuted,
                    border: Border.all(color: p.accent.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    _initial,
                    style: TextStyle(
                      fontFamily: kNeoFontSans,
                      package: kNeoFontPackage,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: p.accent,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: kNeoFontSans,
                          package: kNeoFontPackage,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty)
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: kNeoFontSans,
                            package: kNeoFontPackage,
                            fontSize: 11.5,
                            color: p.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: 6),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared 276px NeoLabs sidebar shell chrome: brand header, scrollable nav
/// items, and pinned footer.
class NeoSidebarShell extends StatelessWidget {
  const NeoSidebarShell({
    super.key,
    required this.header,
    required this.items,
    this.footer,
    this.width = kNeoSidebarWidth,
    this.palette,
  });

  final Widget header;
  final List<Widget> items;
  final Widget? footer;
  final double width;
  final NeoLabsPalette? palette;

  @override
  Widget build(BuildContext context) {
    final p = palette ?? paletteOf(context);
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: p.bgSecondary,
        border: Border(right: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            header,
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: items,
              ),
            ),
            if (footer != null) footer!,
          ],
        ),
      ),
    );
  }
}

/// Responsive NeoLabs app shell:
/// - `>= tabletBreakpoint` (980px): fixed left [sidebar] + [body]
/// - `< mobileBreakpoint` (640px) when [mobileBottomBar] is provided:
///   optional [mobileTopBar] + [body] + [mobileBottomBar]
/// - otherwise: compact [AppBar] with drawer button opening [sidebar]
class NeoResponsiveShell extends StatelessWidget {
  const NeoResponsiveShell({
    super.key,
    required this.sidebar,
    required this.body,
    this.title,
    this.actions,
    this.mobileTopBar,
    this.mobileBottomBar,
    this.tabletBreakpoint = NeoBreakpoints.tablet,
    this.mobileBreakpoint = NeoBreakpoints.mobile,
    this.palette,
  });

  final Widget sidebar;
  final Widget body;
  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? mobileTopBar;
  final Widget? mobileBottomBar;
  final double tabletBreakpoint;
  final double mobileBreakpoint;
  final NeoLabsPalette? palette;

  @override
  Widget build(BuildContext context) {
    final p = palette ?? paletteOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= tabletBreakpoint) {
          return Scaffold(
            backgroundColor: p.bgPrimary,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                sidebar,
                Expanded(child: body),
              ],
            ),
          );
        }
        if (constraints.maxWidth < mobileBreakpoint && mobileBottomBar != null) {
          return Scaffold(
            backgroundColor: p.bgPrimary,
            appBar: mobileTopBar,
            drawer: Drawer(width: kNeoSidebarWidth, child: sidebar),
            body: body,
            bottomNavigationBar: mobileBottomBar,
          );
        }
        return Scaffold(
          backgroundColor: p.bgPrimary,
          appBar: AppBar(title: title, actions: actions),
          drawer: Drawer(width: kNeoSidebarWidth, child: sidebar),
          body: body,
        );
      },
    );
  }
}
