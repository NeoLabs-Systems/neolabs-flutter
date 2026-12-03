# neolabs-flutter

Shared Flutter foundation for the NeoLabs apps (NeoAgent, NeoRouter, NeoCloud, NeoRecall). Reusable authentication and interface components let the apps share behavior and visual design while each app owns its account state, localization and product-specific screens.

| Component | What it gives you |
|---|---|
| `NeoLabsPalette`, `paletteOf` | Shared WCAG AA light and dark color tokens resolving from `Theme.of(context)` |
| `NeoLabsTheme`, `NeoSpacing`, `NeoRadius`, `NeoBreakpoints`, `NeoThemeModeController` | Canonical flat Control Surface `ThemeData`, bundled offline `Geist`/`GeistMono` fonts, spacing/radii/breakpoints, and theme-mode controller |
| `NeoSidebarShell`, `NeoSidebarBrandCard`, `NeoSidebarSubnav`, `NeoSidebarAccountCard`, `NeoResponsiveShell` | Shared 276px sidebar chrome and responsive desktop/tablet/mobile scaffold |
| `NeoSidebarButton` | Sidebar navigation row with selection and hover states |
| `NeoSettingsLayout` | Responsive settings navigation rail and compact layout |
| `NeoSettingsGroup`, `NeoSettingsRow`, `NeoSettingsHeading`, `NeoSettingsCard` | Settings and admin sections: a heading over rows on one card |
| `NeoUpdateController`, `NeoUpdateBanner`, `NeoUpdateSettings` | Server updates from the admin pages: offer, progress across the restart, channel and log |
| `NeoAuthPage`, `NeoAuthCard`, `NeoAuthHeading`, `NeoLabeledField`, `NeoOrDivider`, `NeoQrSignInCard` | Shared sign-in screen layout and form primitives |
| `NeoCredentialFields` | Sign-in and registration fields with app-supplied validation and labels |
| `NeoForgotPasswordDialog` | Password reset dialog with input validation and request state |
| `NeoAccountApi`, `NeoAccountTransport` | Account export download, account deletion, email change and session routes over the app's transport, with the app's paths and field names |
| `NeoConfirmIdentityDialog` | Re-authentication before a sensitive action: password, 2FA code and a typed confirmation phrase |
| `NeoAccountDataGroup` | "Your data" settings card: export download and delete account behind the identity dialog |
| `NeoSessionsController`, `NeoSessionsGroup` | Session list with the current device tagged, ending one session and signing out everywhere |
| `NeoAuthBackdrop`, `NeoAuthQrPlate` | Shared sign-in background and high-contrast QR plate |
| `NeoAuthClient`, `NeoQrPolling` | Login, registration, password reset, QR login, pairing requests and long-poll status polling |
| `NeoHttpClient`, `NeoApiException`, `createNeoHttpClient` | Shared web/native HTTP transport (`X-NeoLabs-Client`, session cookies) and unified error envelope parser |
| `NeoWebAuthnClient`, `createNeoWebAuthnClient` | Cross-platform WebAuthn / passkey ceremony client (`dart:js_interop` on web) |
| `NeoTelemetry`, `NeoTelemetrySettings`, `neoClientHeader` | Manifest-checked client telemetry counter queue and admin transparency settings block |
| `NeoBootSplash`, `NeoBootSplashMotion` | The NeoLabs boot screen: "NeoLabs" inked in by a reading band over the product name. Its web half (`assets/web/boot_splash.css` + `boot_splash.js`, linked from `web/index.html` with `data-product`) runs before Flutter loads; the widget continues on the same clock |
| `NeoHomeBanner` | Dismissible banner shown when redirected from the landing page to `/app/?from=landing` |
| `evaluateNeoPasswordStrength`, `parseNeoPairingLink`, `neoReloadPage` | Shared password policy evaluator, QR pairing URI parser, and web reload helper |

The host app supplies network transport, credentials, session handling, localization and application-specific routing. QR and pairing server primitives live in `neolabs-go`.

```bash
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
```

Licensed under AGPL-3.0, like the apps that use it.

## Desktop server installer

`package:neolabs_flutter/installer.dart` downloads an app's signed server
runtime, verifies and unpacks it, activates it and rolls back if setting it up
fails. The app describes itself with `NeoRuntimeApp`, supplies the wording and
runs its own setup step.
