import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../installer/architecture_stub.dart'
    if (dart.library.ffi) '../installer/architecture_ffi.dart';
import 'installer.dart';
import 'release.dart';
import 'source.dart';
import 'version.dart';

/// Finds this app's newer releases on GitHub and installs them: the state
/// behind the update banner and the settings panel. The app owns the channel
/// and the auto-check preference and passes them in.
class NeoAppUpdater extends ChangeNotifier {
  NeoAppUpdater(this.source, {http.Client? client, String? installedVersion})
    : _client = client ?? http.Client(),
      installedVersion = normalizeAppVersion(
        installedVersion ?? stampedAppVersion,
      ) {
    _installer = NeoAppInstaller(source, _client);
  }

  final NeoAppUpdateSource source;
  final http.Client _client;
  late final NeoAppInstaller _installer;

  /// Empty in development builds, which never offer updates.
  final String installedVersion;

  NeoAppRelease? available;
  bool checking = false;
  bool installing = false;
  NeoAppUpdateProgress? progress;
  NeoAppUpdateException? error;
  DateTime? lastCheckedAt;

  /// Quits the app so a downloaded update can replace it. Desktop shells set
  /// this; elsewhere the system installer takes over.
  Future<void> Function()? quit;

  String? _dismissed;
  Timer? _timer;
  bool _disposed = false;

  /// Whether this build can update itself at all.
  bool get supported =>
      !kIsWeb &&
      installedVersion.isNotEmpty &&
      _installer.assetMatchers.isNotEmpty;

  bool get showBanner {
    final release = available;
    return release != null && (installing || release.version != _dismissed);
  }

  /// Hides the banner until a newer release than the current one appears.
  void dismiss() {
    _dismissed = available?.version;
    _notify();
  }

  /// Checks now and every [every] after, on the channel [channel] names at
  /// that time, until [stopAutomaticChecks].
  void checkAutomatically(
    String Function() channel, {
    Duration every = const Duration(hours: 6),
  }) {
    stopAutomaticChecks();
    if (!supported) return;
    unawaited(check(channel: channel()));
    _timer = Timer.periodic(every, (_) => check(channel: channel()));
  }

  void stopAutomaticChecks() {
    _timer?.cancel();
    _timer = null;
  }

  /// Looks for a release newer than this build on [channel] (`stable` or
  /// `beta`). A failed check keeps what an earlier one found.
  Future<void> check({required String channel}) async {
    if (!supported || checking || installing) return;
    checking = true;
    error = null;
    _notify();
    try {
      final response = await _client.get(
        Uri.https('api.github.com', '/repos/${source.repository}/releases', {
          'per_page': '20',
        }),
        headers: <String, String>{
          ...source.headers,
          'Accept': 'application/vnd.github+json',
        },
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        error = NeoAppUpdateException(
          NeoAppUpdateFailure.checkFailed,
          status: response.statusCode,
        );
        return;
      }
      final releases = jsonDecode(response.body);
      if (releases is! List) {
        throw const FormatException('not a release list');
      }
      final latest = releases
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (json) => NeoAppRelease.fromGithub(
              json,
              channel: channel == 'beta' ? 'beta' : 'stable',
              manifestPrefix: source.manifestPrefix,
              matchers: _installer.assetMatchers,
              architecture: hostArchitecture(),
            ),
          )
          .nonNulls
          .firstOrNull;
      available =
          latest != null && isNewerAppVersion(latest.version, installedVersion)
          ? latest
          : null;
      lastCheckedAt = DateTime.now();
    } on Object catch (failure) {
      error = NeoAppUpdateException(
        NeoAppUpdateFailure.checkFailed,
        detail: '$failure',
      );
    } finally {
      checking = false;
      _notify();
    }
  }

  /// Downloads, verifies and installs [available]. On desktop the app then
  /// quits so the update can replace it and start it again.
  Future<void> install() async {
    final release = available;
    if (release == null || installing) return;
    installing = true;
    error = null;
    progress = null;
    _notify();
    try {
      final handoff = await _installer.install(
        release,
        onProgress: (value) {
          progress = value;
          _notify();
        },
      );
      if (handoff == NeoAppUpdateHandoff.quitToFinish) await quit?.call();
    } on NeoAppUpdateException catch (failure) {
      error = failure;
    } on Object catch (failure) {
      error = NeoAppUpdateException(
        NeoAppUpdateFailure.installFailed,
        detail: '$failure',
      );
    } finally {
      installing = false;
      progress = null;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stopAutomaticChecks();
    _client.close();
    super.dispose();
  }
}
