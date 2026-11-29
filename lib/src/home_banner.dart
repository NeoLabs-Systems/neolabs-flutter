import 'dart:async';

import 'package:flutter/material.dart';

import 'home_banner_stub.dart'
    if (dart.library.js_interop) 'home_banner_web.dart'
    as page;
import 'palette.dart';

/// Signed-in visitors who open a NeoLabs server's landing page (`/`) are sent
/// straight to the web app. The server marks that redirect with this query
/// parameter (`/app/?from=landing`), so the app can offer a way back.
const neoFromLandingParam = 'from';
const neoFromLandingValue = 'landing';

/// The landing page without the redirect: the server serves `/` as it is when
/// this query flag is set.
const neoHomeUrl = '/?home=1';

/// Wording of [NeoHomeBanner]. [NeoHomeBannerStrings.forLocale] picks English
/// or German.
class NeoHomeBannerStrings {
  const NeoHomeBannerStrings({
    this.message = 'You are signed in, so we opened the app.',
    this.back = 'Back to the homepage',
    this.close = 'Close',
  });

  static const english = NeoHomeBannerStrings();
  static const german = NeoHomeBannerStrings(
    message: 'Sie sind angemeldet, deshalb wurde die App geöffnet.',
    back: 'Zurück zur Startseite',
    close: 'Schließen',
  );

  /// German for a `de` locale, English otherwise.
  static NeoHomeBannerStrings forLocale(Locale? locale) =>
      locale?.languageCode == 'de' ? german : english;

  final String message, back, close;
}

/// Wraps the app (for example in `MaterialApp.builder`) and, when the server
/// sent the visitor here from the landing page, shows a small note in the
/// bottom-left corner for a few seconds with a link back to the homepage.
///
/// The note waits until [ready] is true (the app has finished starting), shows
/// once, and stays while the pointer rests on it. Opening the app any other way
/// shows nothing.
class NeoHomeBanner extends StatefulWidget {
  const NeoHomeBanner({
    super.key,
    required this.child,
    this.ready = true,
    this.strings,
    this.duration = const Duration(seconds: 8),
    this.fromLanding,
    this.onBack,
  });

  final Widget child;

  /// Whether the app is ready for the note (for example: signed in and past
  /// the start screen).
  final bool ready;

  /// Wording; by default English or German after the app's locale.
  final NeoHomeBannerStrings? strings;

  /// How long the note stays before it fades out.
  final Duration duration;

  /// Overrides the check of the page address, for tests.
  final bool? fromLanding;

  /// Overrides opening [neoHomeUrl], for tests.
  final VoidCallback? onBack;

  @override
  State<NeoHomeBanner> createState() => _NeoHomeBannerState();
}

class _NeoHomeBannerState extends State<NeoHomeBanner> {
  /// Whether the page was opened from the landing page and the note has not
  /// started yet. Read once per page load: the app may rebuild this widget
  /// from scratch while it starts (a locale loading, for example), after the
  /// address is already cleaned up.
  static bool? _fromLandingPending;

  bool get _pending =>
      widget.fromLanding ?? (_fromLandingPending ??= _cameFromLanding());
  bool _started = false;
  bool _visible = false;
  bool _hovered = false;
  bool _gone = false;
  Timer? _timer;

  static bool _cameFromLanding() {
    if (Uri.base.queryParameters[neoFromLandingParam] != neoFromLandingValue) {
      return false;
    }
    // A reload of the page should not show the note again.
    page.removeQueryParameter(neoFromLandingParam);
    return true;
  }

  @override
  void initState() {
    super.initState();
    _maybeStart();
  }

  @override
  void didUpdateWidget(NeoHomeBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybeStart();
  }

  void _maybeStart() {
    // The flag is read on the first build, before a router may rewrite the address.
    if (!_pending || _started || !widget.ready) return;
    _started = true;
    if (widget.fromLanding == null) _fromLandingPending = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _visible = true);
      _schedule();
    });
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(widget.duration, () {
      if (mounted && !_hovered) setState(() => _visible = false);
    });
  }

  void _hide() {
    _timer?.cancel();
    setState(() => _visible = false);
  }

  void _back() {
    final onBack = widget.onBack;
    if (onBack != null) {
      onBack();
    } else {
      page.open(neoHomeUrl);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_started || _gone) return widget.child;
    final strings =
        widget.strings ??
        NeoHomeBannerStrings.forLocale(Localizations.maybeLocaleOf(context));
    final palette = paletteFor(Theme.of(context).brightness);
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        widget.child,
        Positioned(
          left: 16,
          bottom: 16,
          child: SafeArea(
            child: IgnorePointer(
              ignoring: !_visible,
              child: AnimatedOpacity(
                opacity: _visible ? 1 : 0,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                onEnd: () {
                  if (!_visible && mounted) setState(() => _gone = true);
                },
                child: MouseRegion(
                  onEnter: (_) {
                    _hovered = true;
                    _timer?.cancel();
                  },
                  onExit: (_) {
                    _hovered = false;
                    if (_visible) _schedule();
                  },
                  child: _Note(
                    palette: palette,
                    strings: strings,
                    onBack: _back,
                    onClose: _hide,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({
    required this.palette,
    required this.strings,
    required this.onBack,
    required this.onClose,
  });

  final NeoLabsPalette palette;
  final NeoHomeBannerStrings strings;
  final VoidCallback onBack;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Material(
      color: p.bgCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.border),
      ),
      shadowColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.message,
                      style: TextStyle(
                        color: p.textSecondary,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Semantics(
                      container: true,
                      link: true,
                      child: InkWell(
                        onTap: onBack,
                        borderRadius: BorderRadius.circular(4),
                        child: Text(
                          strings.back,
                          style: TextStyle(
                            color: p.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              // No tooltip: the note sits above the app's Navigator, outside
              // any Overlay.
              IconButton(
                onPressed: onClose,
                visualDensity: VisualDensity.compact,
                iconSize: 16,
                color: p.textMuted,
                icon: Icon(Icons.close, semanticLabel: strings.close),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
