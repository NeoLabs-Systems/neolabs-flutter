import 'package:http/http.dart' as http;

import 'installer_stub.dart' if (dart.library.io) 'installer_io.dart';
import 'release.dart';
import 'source.dart';

enum NeoAppUpdatePhase { downloading, verifying, installing }

class NeoAppUpdateProgress {
  const NeoAppUpdateProgress(this.phase, [this.fraction]);

  final NeoAppUpdatePhase phase;

  /// 0–1 while downloading with a known size, otherwise null.
  final double? fraction;
}

/// What the app has to do once an install has started.
enum NeoAppUpdateHandoff {
  /// The update replaces this app once it exits, then starts it again.
  quitToFinish,

  /// The system installer has taken over and asks the user itself.
  systemInstaller,
}

enum NeoAppUpdateFailure {
  /// The release list could not be read; [NeoAppUpdateException.detail] says why.
  checkFailed,

  /// The release has no signed manifest to check a download against.
  notSigned,

  /// The manifest signature, size or digest did not match.
  verificationFailed,

  /// A download answered [NeoAppUpdateException.status].
  downloadFailed,

  /// The platform install step failed; [NeoAppUpdateException.detail] says how.
  installFailed,

  /// Android needs "install unknown apps" allowed; its settings were opened.
  androidPermission,
}

class NeoAppUpdateException implements Exception {
  const NeoAppUpdateException(this.failure, {this.detail, this.status});

  final NeoAppUpdateFailure failure;
  final String? detail;
  final int? status;

  @override
  String toString() =>
      'NeoAppUpdateException(${failure.name}${detail == null ? '' : ': $detail'})';
}

/// Downloads a release, checks it against the release's signed manifest and
/// installs it the way this platform allows.
abstract class NeoAppInstaller {
  factory NeoAppInstaller(NeoAppUpdateSource source, http.Client client) =
      PlatformAppInstaller;

  /// Asset name tests (lower-cased names), best first. Empty where this app
  /// cannot install its own releases.
  List<bool Function(String)> get assetMatchers;

  /// Throws [NeoAppUpdateException] on failure.
  Future<NeoAppUpdateHandoff> install(
    NeoAppRelease release, {
    required void Function(NeoAppUpdateProgress) onProgress,
  });
}
