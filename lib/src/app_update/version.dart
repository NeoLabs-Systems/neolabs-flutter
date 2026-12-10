/// The release this build was cut from, stamped by CI with
/// `--dart-define=NEOLABS_APP_VERSION=<tag>`. Platform metadata cannot carry
/// it: Flutter writes pubspec's placeholder version into every bundle. Empty
/// in development builds, which therefore never offer updates.
const String stampedAppVersion = String.fromEnvironment('NEOLABS_APP_VERSION');

String normalizeAppVersion(String raw) =>
    raw.trim().replaceFirst(RegExp(r'^[vV]'), '');

/// Whether [candidate] is a later release than [installed]. Labels that are
/// not versions only count as newer when they differ.
bool isNewerAppVersion(String candidate, String installed) {
  final next = NeoAppVersion.tryParse(candidate);
  final current = NeoAppVersion.tryParse(installed);
  if (next == null || current == null) {
    return normalizeAppVersion(candidate) != normalizeAppVersion(installed);
  }
  return next.compareTo(current) > 0;
}

/// `major.minor.patch[-label[.n]][+build]`, ordered the way releases ship:
/// a prerelease sorts before the release it leads up to.
class NeoAppVersion implements Comparable<NeoAppVersion> {
  const NeoAppVersion(
    this.major,
    this.minor,
    this.patch, {
    this.prereleaseLabel,
    this.prereleaseNumber,
    this.build = 0,
  });

  final int major;
  final int minor;
  final int patch;
  final String? prereleaseLabel;
  final int? prereleaseNumber;
  final int build;

  static final RegExp _pattern = RegExp(
    r'^(\d+)\.(\d+)\.(\d+)(?:-([A-Za-z]+)(?:\.(\d+))?)?(?:\+(\d+))?$',
  );

  static NeoAppVersion? tryParse(String raw) {
    final match = _pattern.firstMatch(normalizeAppVersion(raw));
    if (match == null) return null;
    int? number(int group) =>
        match.group(group) == null ? null : int.parse(match.group(group)!);
    return NeoAppVersion(
      number(1)!,
      number(2)!,
      number(3)!,
      prereleaseLabel: match.group(4)?.toLowerCase(),
      prereleaseNumber: number(5),
      build: number(6) ?? 0,
    );
  }

  @override
  int compareTo(NeoAppVersion other) {
    for (final (left, right) in <(int, int)>[
      (major, other.major),
      (minor, other.minor),
      (patch, other.patch),
    ]) {
      if (left != right) return left.compareTo(right);
    }
    final label = prereleaseLabel;
    final otherLabel = other.prereleaseLabel;
    if (label != otherLabel) {
      if (label == null) return 1;
      if (otherLabel == null) return -1;
      return label.compareTo(otherLabel);
    }
    final prerelease = (prereleaseNumber ?? 0).compareTo(
      other.prereleaseNumber ?? 0,
    );
    if (prerelease != 0) return prerelease;
    return build.compareTo(other.build);
  }
}
