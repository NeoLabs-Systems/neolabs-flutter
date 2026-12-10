import 'dart:async';

/// Where an app's releases live and how to tell its own installers apart.
class NeoAppUpdateSource {
  const NeoAppUpdateSource({
    required this.repository,
    required this.manifestPrefix,
    required this.publicKey,
    this.githubToken = '',
    this.acceptsAsset,
    this.androidChannel,
    this.downloadDirectory,
  });

  /// GitHub `owner/name`.
  final String repository;

  /// Name of the signed release manifest before `<version>.json`, e.g.
  /// `neoagent-release-manifest-`.
  final String manifestPrefix;

  /// Ed25519 key the manifest is signed with (raw or SPKI, base64).
  final String publicKey;

  final String githubToken;

  /// Narrows the platform's candidates (lower-cased names) to this build's
  /// kind, e.g. a launcher APK only for the launcher build.
  final bool Function(String name)? acceptsAsset;

  /// Method channel of the app's native APK installer, answering
  /// `canRequestPackageInstalls`, `openInstallUnknownAppsSettings` and
  /// `installApk({apkPath})` with the file under `cache/app_updates`.
  /// Null where the Android app has none; it then offers no updates.
  final String? androidChannel;

  /// Where downloads go; the system temp directory when null. Android needs
  /// the app's cache directory, which its FileProvider shares.
  final FutureOr<String> Function()? downloadDirectory;

  Map<String, String> get headers => <String, String>{
    'User-Agent': 'NeoLabs-Updater',
    if (githubToken.trim().isNotEmpty)
      'Authorization': 'Bearer ${githubToken.trim()}',
  };
}
