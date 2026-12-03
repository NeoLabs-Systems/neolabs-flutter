import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'boot_clock.dart';
import 'palette.dart';
import 'theme.dart';

/// The word every NeoLabs app boots with.
const String _word = 'NeoLabs';

/// Font family of the bundled variable Geist (weight axis 100–900).
const String _variableFamily = 'GeistVariable';

// The resting ink and the product line's colour, beside the palette's text,
// accent and background. Same values as assets/web/boot_splash.css/.js.
const Color _dimDark = Color(0xFF707C71);
const Color _dimLight = Color(0xFF8C9180);
const Color _productDark = Color(0xFF8A9483);
const Color _productLight = Color(0xFF5E6452);

/// One letter of the wordmark at a moment of the boot animation.
@immutable
class NeoBootLetter {
  const NeoBootLetter({required this.weight, required this.inked, required this.lit, required this.idle});

  /// Variable-font weight, 120 (hairline) to 640 (under the reading band).
  final double weight;

  /// 0 while still a dim hairline, 1 once the first pass has inked it in.
  final double inked;

  /// How much the reading band lights this letter, 0–1.
  final double lit;

  /// How far the word has settled into its dimmed loading state, 0–1.
  final double idle;

  /// The letter's colour from the resting ink [dim], full [text] and [accent].
  Color color({required Color dim, required Color text, required Color accent}) {
    final base = Color.lerp(dim, Color.lerp(text, dim, 0.55 * idle), inked)!;
    final lifted = Color.lerp(base, text, lit)!;
    return Color.lerp(lifted, accent, 0.35 * lit * lit)!;
  }
}

/// The boot animation as a function of time; the web splash
/// (assets/web/boot_splash.js) computes the same values. Change them together.
///
/// "NeoLabs" starts as a thin, dim hairline. A band sweeping left to right
/// inks each letter in over the first 1.3 s; from 1.5 s the word dims a little
/// and the band keeps reading across every 2.7 s, lifting each letter's weight
/// and light with a touch of gold.
abstract final class NeoBootSplashMotion {
  static const int _span = 11; // letters + 4, so the band enters and leaves off-word

  /// The letters at [seconds] since the splash appeared; null holds the word
  /// still and fully inked, for reduced motion.
  static List<NeoBootLetter> at(double? seconds) {
    if (seconds == null) {
      return List.filled(_word.length, const NeoBootLetter(weight: 420, inked: 1, lit: 0, idle: 0));
    }
    final t = seconds;
    final ink = (t - 0.12) / 1.2 * _span - 2;
    final idle = _clamp((t - 1.5) / 0.9);
    final band = t > 1.5 ? ((t - 1.5) / 2.7) % 1 * _span - 2 : -10.0;
    return List.generate(_word.length, (i) {
      final inked = _easeOut((ink - i + 0.5) / 1.6);
      final d = band - i;
      final lit = math.exp(-(d * d) / 1.6) * idle;
      return NeoBootLetter(weight: 120 + 300 * inked + 220 * lit, inked: inked, lit: lit, idle: idle);
    });
  }

  static double _clamp(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);

  /// Cubic ease-out, as in the web splash.
  static double _easeOut(double x) {
    final c = 1 - _clamp(x);
    return 1 - c * c * c;
  }
}

/// Full-screen NeoLabs boot screen: the "NeoLabs" wordmark inked in by a
/// reading band, with the [product] name beneath. On the web it continues the
/// HTML splash from assets/web/boot_splash.js on the same clock, so the hand
/// over to Flutter is invisible. Holds still when the platform asks for
/// reduced motion.
class NeoBootSplash extends StatefulWidget {
  const NeoBootSplash({super.key, required this.product, this.semanticLabel});

  /// The app's name, e.g. "NeoAgent".
  final String product;

  /// Announced to assistive technology; defaults to "Loading [product]".
  final String? semanticLabel;

  @override
  State<NeoBootSplash> createState() => _NeoBootSplashState();
}

class _NeoBootSplashState extends State<NeoBootSplash> with SingleTickerProviderStateMixin {
  /// Seconds since the splash first appeared (web: since the HTML splash).
  final ValueNotifier<double> _seconds = ValueNotifier<double>(0);
  late final Duration _offset = neoBootSplashElapsed();
  Ticker? _ticker;

  @override
  void initState() {
    super.initState();
    _seconds.value = _offset.inMicroseconds / 1e6;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker?.dispose();
      _ticker = null;
    } else {
      _ticker ??= createTicker((elapsed) => _seconds.value = (_offset + elapsed).inMicroseconds / 1e6)..start();
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final palette = paletteFor(dark ? Brightness.dark : Brightness.light);
    final dim = dark ? _dimDark : _dimLight;
    final animate = _ticker != null;
    return Semantics(
      label: widget.semanticLabel ?? 'Loading ${widget.product}',
      liveRegion: true,
      child: ExcludeSemantics(
        child: ColoredBox(
          color: palette.bgPrimary,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // The first web frame can lay out before the window has a size;
              // with no area there is nothing to fit the word into.
              if (constraints.biggest.isEmpty) return const SizedBox.expand();
              // 46px on a 390px phone, 64px from ~560px up, as in the CSS.
              final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 1024.0;
              final size = (width * 0.118).clamp(44.0, 64.0);
              return Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      ListenableBuilder(
                        listenable: _seconds,
                        builder: (context, _) {
                          final letters = NeoBootSplashMotion.at(animate ? _seconds.value : null);
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              for (var i = 0; i < _word.length; i++)
                                Text(
                                  _word[i],
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    fontFamily: _variableFamily,
                                    package: kNeoFontPackage,
                                    fontSize: size,
                                    height: 1,
                                    letterSpacing: -0.03 * size,
                                    fontVariations: <FontVariation>[FontVariation.weight(letters[i].weight)],
                                    color: letters[i].color(dim: dim, text: palette.textPrimary, accent: palette.accent),
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 22),
                      Text(
                        widget.product.toUpperCase(),
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontFamily: kNeoFontMono,
                          package: kNeoFontPackage,
                          fontSize: 11,
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 11 * 0.3,
                          color: dark ? _productDark : _productLight,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
