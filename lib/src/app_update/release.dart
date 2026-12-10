import 'version.dart';

class NeoAppAsset {
  const NeoAppAsset({
    required this.name,
    required this.downloadUrl,
    this.sizeBytes,
  });

  final String name;
  final String downloadUrl;
  final int? sizeBytes;
}

/// A release that has something this device can install.
class NeoAppRelease {
  const NeoAppRelease({
    required this.version,
    required this.channel,
    required this.htmlUrl,
    required this.asset,
    this.manifest,
    this.manifestSignature,
  });

  final String version;
  final String channel;
  final String htmlUrl;
  final NeoAppAsset asset;

  /// The signed digest list of every release asset; installs check the
  /// download against it before running anything.
  final NeoAppAsset? manifest;
  final NeoAppAsset? manifestSignature;

  /// Reads one entry of GitHub's release list. Null for drafts, releases off
  /// [channel], and releases with nothing [matchers] accept.
  static NeoAppRelease? fromGithub(
    Map<dynamic, dynamic> json, {
    required String channel,
    required String manifestPrefix,
    required List<bool Function(String)> matchers,
    required String? architecture,
  }) {
    final prerelease = json['prerelease'] == true;
    if (json['draft'] == true || (channel == 'stable' && prerelease)) {
      return null;
    }
    final rawAssets = json['assets'];
    if (rawAssets is! List) return null;
    final assets = <NeoAppAsset>[
      for (final raw in rawAssets.whereType<Map<dynamic, dynamic>>())
        NeoAppAsset(
          name: raw['name']?.toString().trim() ?? '',
          downloadUrl: raw['browser_download_url']?.toString().trim() ?? '',
          sizeBytes: raw['size'] is num ? (raw['size'] as num).toInt() : null,
        ),
    ].where((a) => a.name.isNotEmpty && a.downloadUrl.isNotEmpty).toList();

    final asset = selectAppReleaseAsset(
      assets,
      matchers: matchers,
      architecture: architecture,
    );
    final tag = json['tag_name']?.toString().trim() ?? '';
    final version = normalizeAppVersion(
      tag.isNotEmpty ? tag : json['name']?.toString() ?? '',
    );
    if (asset == null || version.isEmpty) return null;

    NeoAppAsset? named(String name) =>
        assets.where((a) => a.name == name).firstOrNull;
    final manifestName = '$manifestPrefix$version.json';
    return NeoAppRelease(
      version: version,
      channel: prerelease ? 'beta' : 'stable',
      htmlUrl: json['html_url']?.toString() ?? '',
      asset: asset,
      manifest: named(manifestName),
      manifestSignature: named('$manifestName.sig'),
    );
  }
}

const Map<String, List<String>> _architectureAliases = <String, List<String>>{
  'arm64': <String>['arm64', 'aarch64'],
  'x64': <String>['x64', 'x86_64', 'amd64'],
};

/// Releases also carry the standalone CLI, signed runtime packages, firmware
/// and metadata. None of those are the app, and an extension match alone
/// happily picks one of them.
bool _isApplicationAsset(String name) {
  const foreign = <String>[
    '-cli-',
    'runtime',
    'manifest',
    'metadata',
    'firmware',
    'sha256',
  ];
  if (foreign.any(name.contains)) return false;
  return !name.endsWith('.sig') && !name.endsWith('.json');
}

/// An asset tagged for another processor is never a candidate; an untagged one
/// still is, because a universal installer carries no architecture at all.
bool _matchesArchitecture(String name, String? architecture) {
  if (architecture == null) return true;
  final wanted = _architectureAliases[architecture] ?? const <String>[];
  if (wanted.any(name.contains)) return true;
  return !_architectureAliases.entries
      .where((entry) => entry.key != architecture)
      .expand((entry) => entry.value)
      .any(name.contains);
}

/// Picks the asset for this platform, preferring one that names [architecture]
/// over an untagged one. [matchers] see lower-cased names, best first.
NeoAppAsset? selectAppReleaseAsset(
  List<NeoAppAsset> assets, {
  required List<bool Function(String)> matchers,
  required String? architecture,
}) {
  final wanted = _architectureAliases[architecture] ?? const <String>[];
  bool tagged(NeoAppAsset asset) =>
      wanted.any(asset.name.toLowerCase().contains);
  final candidates =
      assets
          .where((asset) => _isApplicationAsset(asset.name.toLowerCase()))
          .where(
            (asset) =>
                _matchesArchitecture(asset.name.toLowerCase(), architecture),
          )
          .toList()
        ..sort((left, right) {
          if (tagged(left) == tagged(right)) return 0;
          return tagged(left) ? -1 : 1;
        });

  for (final matcher in matchers) {
    for (final asset in candidates) {
      if (matcher(asset.name.toLowerCase())) return asset;
    }
  }
  return null;
}
