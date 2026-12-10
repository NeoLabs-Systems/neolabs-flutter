import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:neolabs_flutter/neolabs_flutter.dart';

const String _manifestPrefix = 'app-release-manifest-';

Map<String, Object?> _asset(String name, {int size = 10}) => <String, Object?>{
  'name': name,
  'browser_download_url': 'https://downloads.test/$name',
  'size': size,
};

Map<String, Object?> _release(
  String tag, {
  bool prerelease = true,
  List<String> assets = const <String>[],
}) => <String, Object?>{
  'tag_name': 'v$tag',
  'prerelease': prerelease,
  'html_url': 'https://releases.test/$tag',
  'assets': <Object?>[for (final name in assets) _asset(name)],
};

bool _windowsSetup(String name) =>
    name.endsWith('.exe') && name.contains('setup');

NeoAppUpdateStrings _strings() => NeoAppUpdateStrings(
  available: (version) => 'Version $version is available.',
  upToDate: 'Up to date',
  updateNow: 'Update now',
  notNow: 'Not now',
  retry: 'Retry',
  checkNow: 'Check now',
  downloading: 'Downloading',
  verifying: 'Verifying',
  installing: 'Installing',
  status: (installed, checked) => '$installed, $checked',
  neverChecked: 'never',
  checkedAt: (time) => '$time',
  stable: 'Stable',
  beta: 'Beta',
  checkAutomatically: 'Automatically',
  checkFailed: (status, detail) => 'Check failed $status',
  notSigned: 'Not signed',
  verificationFailed: 'Verification failed',
  downloadFailed: (status) => 'HTTP $status',
  installFailed: (detail) => 'Install failed',
  allowUnknownApps: 'Allow',
);

void main() {
  group('isNewerAppVersion', () {
    test('orders betas before their release and by number', () {
      expect(isNewerAppVersion('3.11.1-beta.23', '3.11.1-beta.22'), isTrue);
      expect(isNewerAppVersion('3.11.1-beta.10', '3.11.1-beta.9'), isTrue);
      expect(isNewerAppVersion('3.11.1', '3.11.1-beta.22'), isTrue);
      expect(isNewerAppVersion('3.11.1-beta.22', '3.11.1'), isFalse);
      expect(isNewerAppVersion('v3.11.1-beta.22', '3.11.1-beta.22'), isFalse);
      expect(isNewerAppVersion('3.12.0-beta.1', '3.11.9'), isTrue);
    });
  });

  group('NeoAppRelease.fromGithub', () {
    test('picks the setup for this architecture and the signed manifest', () {
      final release = NeoAppRelease.fromGithub(
        _release(
          '3.11.1-beta.22',
          assets: <String>[
            'app-cli-windows-x64-3.11.1-beta.22.exe',
            'app-windows-arm64-setup-3.11.1-beta.22.exe',
            'app-windows-x64-setup-3.11.1-beta.22.exe',
            '${_manifestPrefix}3.11.1-beta.22.json',
            '${_manifestPrefix}3.11.1-beta.22.json.sig',
          ],
        ),
        channel: 'beta',
        manifestPrefix: _manifestPrefix,
        matchers: <bool Function(String)>[_windowsSetup],
        architecture: 'x64',
      )!;
      expect(release.version, '3.11.1-beta.22');
      expect(release.asset.name, 'app-windows-x64-setup-3.11.1-beta.22.exe');
      expect(release.manifest?.name, '${_manifestPrefix}3.11.1-beta.22.json');
      expect(release.manifestSignature?.name, endsWith('.json.sig'));
    });

    test('keeps the stable channel off prereleases', () {
      expect(
        NeoAppRelease.fromGithub(
          _release(
            '3.11.1-beta.22',
            assets: <String>['app-windows-x64-setup-3.11.1-beta.22.exe'],
          ),
          channel: 'stable',
          manifestPrefix: _manifestPrefix,
          matchers: <bool Function(String)>[_windowsSetup],
          architecture: 'x64',
        ),
        isNull,
      );
    });

    test('skips releases with only the CLI or runtime', () {
      expect(
        NeoAppRelease.fromGithub(
          _release(
            '3.11.1-beta.22',
            assets: <String>[
              'app-cli-windows-x64-3.11.1-beta.22.exe',
              'app-runtime-windows-x64-3.11.1-beta.22.zip',
            ],
          ),
          channel: 'beta',
          manifestPrefix: _manifestPrefix,
          matchers: <bool Function(String)>[
            _windowsSetup,
            (name) => name.endsWith('.zip'),
          ],
          architecture: 'x64',
        ),
        isNull,
      );
    });
  });

  group('NeoAppUpdater', () {
    // The test host is a desktop, so the updater looks for its installer
    // (.dmg on macOS, .exe setup on Windows, a package on Linux).
    const installerNames = <String>[
      'app-1.1.0.dmg',
      'app-windows-x64-setup-1.1.0.exe',
      'app-linux-amd64-1.1.0.deb',
    ];

    late SimpleKeyPair keyPair;
    late String publicKey;

    setUpAll(() async {
      keyPair = await Ed25519().newKeyPair();
      publicKey = base64Encode(
        (await keyPair.extractPublicKey()).bytes,
      );
    });

    Future<MockClient> server({
      required List<int> installer,
      required List<int> listed,
      bool signed = true,
    }) async {
      final manifest = utf8.encode(
        jsonEncode(<String, Object?>{
          'schemaVersion': 1,
          'version': '1.1.0',
          'assets': <Object?>[
            for (final name in installerNames)
              <String, Object?>{
                'name': name,
                'sizeBytes': listed.length,
                'sha256': crypto.sha256.convert(listed).toString(),
              },
          ],
        }),
      );
      final signature = base64Encode(
        (await Ed25519().sign(manifest, keyPair: keyPair)).bytes,
      );
      return MockClient((request) async {
        final path = request.url.path;
        if (request.url.host == 'api.github.com') {
          return http.Response(
            jsonEncode(<Object?>[
              _release(
                '1.1.0',
                prerelease: false,
                assets: <String>[
                  ...installerNames,
                  if (signed) ...<String>[
                    '${_manifestPrefix}1.1.0.json',
                    '${_manifestPrefix}1.1.0.json.sig',
                  ],
                ],
              ),
            ]),
            200,
          );
        }
        if (path.endsWith('.json')) return http.Response.bytes(manifest, 200);
        if (path.endsWith('.sig')) return http.Response(signature, 200);
        return http.Response.bytes(installer, 200);
      });
    }

    NeoAppUpdater updater(http.Client client) => NeoAppUpdater(
      NeoAppUpdateSource(
        repository: 'neolabs/app',
        manifestPrefix: _manifestPrefix,
        publicKey: publicKey,
      ),
      client: client,
      installedVersion: '1.0.0',
    );

    test('finds a newer release and nothing for the same version', () async {
      final client = await server(installer: <int>[1], listed: <int>[1]);
      final newer = updater(client);
      await newer.check(channel: 'stable');
      expect(newer.available?.version, '1.1.0');
      expect(newer.showBanner, isTrue);
      newer.dismiss();
      expect(newer.showBanner, isFalse);

      final current = NeoAppUpdater(
        newer.source,
        client: client,
        installedVersion: '1.1.0',
      );
      await current.check(channel: 'stable');
      expect(current.available, isNull);
    });

    test('development builds without a version never check', () async {
      final client = await server(installer: <int>[1], listed: <int>[1]);
      final unversioned = NeoAppUpdater(
        updater(client).source,
        client: client,
        installedVersion: '',
      );
      expect(unversioned.supported, isFalse);
      await unversioned.check(channel: 'stable');
      expect(unversioned.available, isNull);
    });

    test('refuses a release without a signed manifest', () async {
      final subject = updater(
        await server(installer: <int>[1], listed: <int>[1], signed: false),
      );
      await subject.check(channel: 'stable');
      await subject.install();
      expect(subject.error?.failure, NeoAppUpdateFailure.notSigned);
      expect(subject.installing, isFalse);
    });

    test('discards a download that does not match the manifest', () async {
      final subject = updater(
        await server(installer: <int>[1, 2, 3], listed: <int>[9, 9, 9]),
      );
      await subject.check(channel: 'stable');
      await subject.install();
      expect(subject.error?.failure, NeoAppUpdateFailure.verificationFailed);
    });

    test('rejects a manifest signed by another key', () async {
      final subject = NeoAppUpdater(
        NeoAppUpdateSource(
          repository: 'neolabs/app',
          manifestPrefix: _manifestPrefix,
          publicKey: base64Encode(
            (await (await Ed25519().newKeyPair()).extractPublicKey()).bytes,
          ),
        ),
        client: await server(installer: <int>[1], listed: <int>[1]),
        installedVersion: '1.0.0',
      );
      await subject.check(channel: 'stable');
      await subject.install();
      expect(subject.error?.failure, NeoAppUpdateFailure.verificationFailed);
    });

    testWidgets('the banner offers the release and hides once put off', (
      tester,
    ) async {
      final subject = updater(
        await tester.runAsync(
              () => server(installer: <int>[1], listed: <int>[1]),
            )
            as http.Client,
      );
      await tester.runAsync(() => subject.check(channel: 'stable'));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NeoAppUpdateBanner(
              palette: darkPalette,
              updater: subject,
              strings: _strings(),
            ),
          ),
        ),
      );
      expect(find.text('Version 1.1.0 is available.'), findsOneWidget);
      await tester.tap(find.text('Not now'));
      await tester.pump();
      expect(find.text('Version 1.1.0 is available.'), findsNothing);
    });
  });
}
