import 'boot_clock_stub.dart'
    if (dart.library.js_interop) 'boot_clock_web.dart';

/// How long the web boot splash (assets/web/boot_splash.js) has been on
/// screen, so NeoBootSplash continues its animation from the same moment.
/// Zero on other platforms and when the page has no web splash.
Duration neoBootSplashElapsed() => platformBootSplashElapsed();
