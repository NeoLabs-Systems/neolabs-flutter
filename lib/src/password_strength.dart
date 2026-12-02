// Mirrors neolabs-go/pwpolicy rule for rule, so clients accept exactly the
// passwords the server will accept.

const int neoMinPasswordLength = 8;
const int neoMinPasswordScore = 3;

const List<String> _commonPatterns = <String>[
  'password',
  '123456',
  'qwerty',
  'letmein',
  'welcome',
  'admin',
  'neoagent',
  'neocloud',
  'neorecall',
  'neorouter',
];

const List<String> _sequences = <String>[
  'abcdefghijklmnopqrstuvwxyz',
  '0123456789',
  'qwertyuiopasdfghjklzxcvbnm',
];

/// Result of evaluating a candidate password against the NeoLabs policy.
class NeoPasswordStrength {
  const NeoPasswordStrength({
    required this.score,
    required this.containsUserInfo,
    required this.obviousPattern,
    required this.hasMinimumLength,
    required this.isAcceptable,
  });

  final int score;
  final bool containsUserInfo;
  final bool obviousPattern;
  final bool hasMinimumLength;

  /// Whether the server's policy accepts this password.
  final bool isAcceptable;
}

/// Returns true if [password] contains a 4-character ascending or descending
/// alphabetic, numeric, or keyboard sequence.
bool neoHasSequentialPattern(String password) {
  final value = password.toLowerCase();
  for (final sequence in _sequences) {
    for (var index = 0; index <= sequence.length - 4; index += 1) {
      final fragment = sequence.substring(index, index + 4);
      final reverse = fragment.split('').reversed.join();
      if (value.contains(fragment) || value.contains(reverse)) {
        return true;
      }
    }
  }
  return false;
}

String _normalizeContextValue(String value) =>
    value.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

/// Evaluates [password] against the shared NeoLabs password policy.
NeoPasswordStrength evaluateNeoPasswordStrength({
  required String password,
  String username = '',
  String email = '',
  List<String> extraCommonPatterns = const <String>[],
}) {
  final value = password;
  final normalized = value.toLowerCase();
  final length = value.length;
  final varietyCount = <RegExp>[
    RegExp(r'[a-z]'),
    RegExp(r'[A-Z]'),
    RegExp(r'[0-9]'),
    RegExp(r'[^A-Za-z0-9]'),
  ].where((pattern) => pattern.hasMatch(value)).length;
  final uniqueChars = value.runes.toSet().length;

  final identifiers = <String>[
    _normalizeContextValue(username),
    _normalizeContextValue(email),
    _normalizeContextValue(email.split('@').first),
  ].where((item) => item.length >= 3);
  final containsUserInfo = identifiers.any(normalized.contains);
  final patterns = extraCommonPatterns.isEmpty
      ? _commonPatterns
      : <String>[..._commonPatterns, ...extraCommonPatterns];
  final usesCommonPattern = patterns.any(normalized.contains);
  final sequential = neoHasSequentialPattern(value);
  final repeatedRuns = RegExp(r'(.)\1{2,}').hasMatch(value);
  final obviousPattern = usesCommonPattern || sequential || repeatedRuns;

  var score = 0;
  if (length >= neoMinPasswordLength) score += 1;
  if (length >= 12) score += 1;
  if (varietyCount >= 3) score += 1;
  if (varietyCount == 4 || length >= 16 || uniqueChars >= 10) score += 1;
  if (containsUserInfo || obviousPattern) score -= 1;
  score = score.clamp(0, 4);

  final hasMinimumLength = length >= neoMinPasswordLength;
  return NeoPasswordStrength(
    score: score,
    containsUserInfo: containsUserInfo,
    obviousPattern: obviousPattern,
    hasMinimumLength: hasMinimumLength,
    isAcceptable:
        hasMinimumLength &&
        score >= neoMinPasswordScore &&
        !containsUserInfo &&
        !usesCommonPattern &&
        !sequential,
  );
}
