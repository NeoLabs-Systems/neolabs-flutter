import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../installer/release.dart' show decodeRuntimeSigningPublicKey;
import 'installer.dart';
import 'release.dart';
import 'source.dart';

const int _manifestLimitBytes = 2 * 1024 * 1024;

class PlatformAppInstaller implements NeoAppInstaller {
  PlatformAppInstaller(this._source, this._client);

  final NeoAppUpdateSource _source;
  final http.Client _client;

  MethodChannel? get _android => _source.androidChannel == null
      ? null
      : MethodChannel(_source.androidChannel!);

  /// Set when this Linux app runs from an AppImage, which it can replace.
  String? get _appImage {
    final path = Platform.environment['APPIMAGE']?.trim() ?? '';
    return Platform.isLinux && path.isNotEmpty ? path : null;
  }

  @override
  List<bool Function(String)> get assetMatchers {
    final accepts = _source.acceptsAsset ?? (_) => true;
    bool Function(String) kind(bool Function(String) test) =>
        (name) => test(name) && accepts(name);
    if (Platform.isAndroid) {
      if (_android == null) return const <bool Function(String)>[];
      return <bool Function(String)>[kind((name) => name.endsWith('.apk'))];
    }
    if (Platform.isWindows) {
      return <bool Function(String)>[
        kind((name) => name.endsWith('.exe') && name.contains('setup')),
      ];
    }
    if (Platform.isMacOS) {
      return <bool Function(String)>[kind((name) => name.endsWith('.dmg'))];
    }
    if (Platform.isLinux) {
      final appImage = kind((name) => name.endsWith('.appimage'));
      return <bool Function(String)>[
        if (_appImage != null) appImage,
        kind((name) => name.endsWith('.deb')),
        kind((name) => name.endsWith('.rpm')),
        appImage,
      ];
    }
    return const <bool Function(String)>[];
  }

  @override
  Future<NeoAppUpdateHandoff> install(
    NeoAppRelease release, {
    required void Function(NeoAppUpdateProgress) onProgress,
  }) async {
    if (Platform.isAndroid) await _ensureAndroidMayInstall();
    onProgress(const NeoAppUpdateProgress(NeoAppUpdatePhase.downloading));
    final expected = await _expectedDigest(release);
    final file = await _download(release.asset, onProgress);
    onProgress(const NeoAppUpdateProgress(NeoAppUpdatePhase.verifying));
    await _verify(file, expected);
    onProgress(const NeoAppUpdateProgress(NeoAppUpdatePhase.installing));
    try {
      if (Platform.isAndroid) return await _installAndroid(file);
      if (Platform.isWindows) return await _installWindows(file);
      if (Platform.isMacOS) return await _installMacOS(file);
      return await _installLinux(file);
    } on NeoAppUpdateException {
      rethrow;
    } on Object catch (error) {
      throw NeoAppUpdateException(
        NeoAppUpdateFailure.installFailed,
        detail: '$error',
      );
    }
  }

  // ---- Download and verification -------------------------------------------

  /// The asset's digest from the release manifest, once its signature checks
  /// out against the key this build trusts.
  Future<({String sha256, int size})> _expectedDigest(
    NeoAppRelease release,
  ) async {
    final manifest = release.manifest;
    final signature = release.manifestSignature;
    if (manifest == null || signature == null) {
      throw const NeoAppUpdateException(NeoAppUpdateFailure.notSigned);
    }
    final manifestBytes = await _fetch(manifest.downloadUrl);
    final signatureText = utf8.decode(await _fetch(signature.downloadUrl));
    try {
      final valid = await Ed25519().verify(
        manifestBytes,
        signature: Signature(
          base64Decode(signatureText.trim()),
          publicKey: SimplePublicKey(
            decodeRuntimeSigningPublicKey(_source.publicKey),
            type: KeyPairType.ed25519,
          ),
        ),
      );
      if (!valid) throw const FormatException('signature');
      final decoded = jsonDecode(utf8.decode(manifestBytes)) as Map;
      final entry = (decoded['assets'] as List).whereType<Map>().firstWhere(
        (entry) => entry['name'] == release.asset.name,
      );
      return (
        sha256: (entry['sha256'] as String).toLowerCase(),
        size: (entry['sizeBytes'] as num).toInt(),
      );
    } on Object {
      throw const NeoAppUpdateException(NeoAppUpdateFailure.verificationFailed);
    }
  }

  Future<http.StreamedResponse> _get(String url) async {
    final response = await _client.send(
      http.Request('GET', Uri.parse(url))..headers.addAll(_source.headers),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw NeoAppUpdateException(
        NeoAppUpdateFailure.downloadFailed,
        status: response.statusCode,
      );
    }
    return response;
  }

  Future<List<int>> _fetch(String url) async {
    final bytes = <int>[];
    await for (final chunk in (await _get(url)).stream) {
      bytes.addAll(chunk);
      if (bytes.length > _manifestLimitBytes) {
        throw const NeoAppUpdateException(
          NeoAppUpdateFailure.verificationFailed,
        );
      }
    }
    return bytes;
  }

  Future<File> _download(
    NeoAppAsset asset,
    void Function(NeoAppUpdateProgress) onProgress,
  ) async {
    final base =
        await _source.downloadDirectory?.call() ?? Directory.systemTemp.path;
    final directory = Directory('$base/app_updates');
    if (directory.existsSync()) directory.deleteSync(recursive: true);
    directory.createSync(recursive: true);
    final file = File(
      '${directory.path}/${asset.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}',
    );

    final response = await _get(asset.downloadUrl);
    final total = response.contentLength ?? asset.sizeBytes;
    final sink = file.openWrite();
    var received = 0;
    var reported = 0.0;
    try {
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total != null && total > 0) {
          final fraction = (received / total).clamp(0.0, 1.0);
          if (fraction - reported >= 0.01) {
            reported = fraction;
            onProgress(
              NeoAppUpdateProgress(NeoAppUpdatePhase.downloading, fraction),
            );
          }
        }
      }
    } finally {
      await sink.close();
    }
    return file;
  }

  Future<void> _verify(File file, ({String sha256, int size}) expected) async {
    final matches =
        await file.length() == expected.size &&
        (await sha256.bind(file.openRead()).first).toString() ==
            expected.sha256;
    if (!matches) {
      await file.delete();
      throw const NeoAppUpdateException(NeoAppUpdateFailure.verificationFailed);
    }
  }

  // ---- Platform installs ---------------------------------------------------

  Future<void> _ensureAndroidMayInstall() async {
    final channel = _android!;
    final allowed = await channel.invokeMethod<bool>(
      'canRequestPackageInstalls',
    );
    if (allowed == true) return;
    await channel.invokeMethod<void>('openInstallUnknownAppsSettings');
    throw const NeoAppUpdateException(NeoAppUpdateFailure.androidPermission);
  }

  Future<NeoAppUpdateHandoff> _installAndroid(File apk) async {
    final launched = await _android!.invokeMethod<bool>(
      'installApk',
      <String, dynamic>{'apkPath': apk.path},
    );
    if (launched != true) {
      throw const NeoAppUpdateException(NeoAppUpdateFailure.installFailed);
    }
    return NeoAppUpdateHandoff.systemInstaller;
  }

  /// The Inno Setup installer elevates itself, closes this app through the
  /// Restart Manager and, asked with /RELAUNCH=1, starts it again.
  Future<NeoAppUpdateHandoff> _installWindows(File setup) async {
    await Process.start(setup.path, const <String>[
      '/SILENT',
      '/SUPPRESSMSGBOXES',
      '/NORESTART',
      '/CLOSEAPPLICATIONS',
      '/RELAUNCH=1',
    ], mode: ProcessStartMode.detached);
    return NeoAppUpdateHandoff.quitToFinish;
  }

  /// Copies the new bundle next to the running one, then swaps them once this
  /// app has quit. A bundle it cannot write to (a read-only or translocated
  /// location) gets the disk image opened instead.
  Future<NeoAppUpdateHandoff> _installMacOS(File dmg) async {
    final bundle = _runningMacBundle();
    final parent = bundle?.parent;
    if (bundle == null || parent == null || !await _writable(parent)) {
      await _run('open', <String>[dmg.path]);
      return NeoAppUpdateHandoff.systemInstaller;
    }
    final mount = await Directory.systemTemp.createTemp('neolabs-update-');
    await _run('hdiutil', <String>[
      'attach', dmg.path, '-nobrowse', '-readonly', '-noautoopen', //
      '-mountpoint', mount.path,
    ]);
    final staged = '${parent.path}/.neolabs-update.app';
    try {
      final source = mount
          .listSync()
          .whereType<Directory>()
          .firstWhere((entry) => entry.path.endsWith('.app'));
      if (Directory(staged).existsSync()) {
        Directory(staged).deleteSync(recursive: true);
      }
      await _run('ditto', <String>[source.path, staged]);
    } finally {
      await _run('hdiutil', <String>['detach', mount.path, '-quiet']);
    }
    await _swapAfterExit(
      replace: bundle.path,
      staged: staged,
      relaunch: 'open "\$2"',
    );
    return NeoAppUpdateHandoff.quitToFinish;
  }

  /// An AppImage is replaced in place; installed packages go to the desktop's
  /// software installer, which needs the user's password anyway.
  Future<NeoAppUpdateHandoff> _installLinux(File download) async {
    final appImage = _appImage;
    if (appImage == null ||
        !download.path.toLowerCase().endsWith('.appimage')) {
      await _run('xdg-open', <String>[download.path]);
      return NeoAppUpdateHandoff.systemInstaller;
    }
    final staged = '$appImage.update';
    await download.copy(staged);
    await _run('chmod', <String>['755', staged]);
    await _swapAfterExit(
      replace: appImage,
      staged: staged,
      relaunch: 'nohup "\$2" >/dev/null 2>&1 &',
    );
    return NeoAppUpdateHandoff.quitToFinish;
  }

  Directory? _runningMacBundle() {
    var directory = File(Platform.resolvedExecutable).parent;
    while (directory.path != directory.parent.path) {
      if (directory.path.endsWith('.app')) return directory;
      directory = directory.parent;
    }
    return null;
  }

  Future<bool> _writable(Directory directory) async {
    try {
      final probe = File('${directory.path}/.neolabs-update-probe');
      await probe.writeAsString('');
      await probe.delete();
      return true;
    } on FileSystemException {
      return false;
    }
  }

  /// Waits in a detached shell for this process to exit, moves [staged] over
  /// [replace] and starts the result.
  Future<void> _swapAfterExit({
    required String replace,
    required String staged,
    required String relaunch,
  }) async {
    final script =
        'while kill -0 "\$1" 2>/dev/null; do sleep 0.2; done; '
        'rm -rf "\$2" && mv "\$3" "\$2" && $relaunch';
    await Process.start('/bin/sh', <String>[
      '-c', script, 'neolabs-update', '$pid', replace, staged, //
    ], mode: ProcessStartMode.detached);
  }

  Future<void> _run(String executable, List<String> arguments) async {
    final result = await Process.run(executable, arguments);
    if (result.exitCode != 0) {
      throw NeoAppUpdateException(
        NeoAppUpdateFailure.installFailed,
        detail: '$executable: ${'${result.stderr}'.trim()}',
      );
    }
  }
}
