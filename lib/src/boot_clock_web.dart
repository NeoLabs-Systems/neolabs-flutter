import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Set by assets/web/boot_splash.js to `performance.now()` when it drew the
/// splash.
@JS('__neolabsBootStart')
external JSNumber? get _bootStart;

Duration platformBootSplashElapsed() {
  final start = _bootStart;
  if (start == null) return Duration.zero;
  final ms = web.window.performance.now() - start.toDartDouble;
  if (!ms.isFinite || ms <= 0) return Duration.zero;
  return Duration(microseconds: (ms * 1000).round());
}
