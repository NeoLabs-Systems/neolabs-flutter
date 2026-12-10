import 'package:http/http.dart' as http;

import 'installer.dart';
import 'release.dart';
import 'source.dart';

/// Web apps update by reloading, so they never install releases.
class PlatformAppInstaller implements NeoAppInstaller {
  PlatformAppInstaller(NeoAppUpdateSource source, http.Client client);

  @override
  List<bool Function(String)> get assetMatchers =>
      const <bool Function(String)>[];

  @override
  Future<NeoAppUpdateHandoff> install(
    NeoAppRelease release, {
    required void Function(NeoAppUpdateProgress) onProgress,
  }) async => throw const NeoAppUpdateException(
    NeoAppUpdateFailure.installFailed,
  );
}
