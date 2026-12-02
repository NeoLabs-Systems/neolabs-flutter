import 'page_reload_stub.dart'
    if (dart.library.js_interop) 'page_reload_web.dart';

/// Reloads the current web page (e.g. after an update replaces the web client).
/// No-op on non-web platforms.
void neoReloadPage() => platformReloadPage();
