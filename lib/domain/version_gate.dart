/// What the interface must do about this build's version, as the service's
/// config demands it (PRD UPD-01). The thresholds themselves always come from
/// the service; nothing here decides when an update is due.
enum UpdateVerdict {
  /// The build may be used as it is.
  none,

  /// The build is below the service's minimum: an update is suggested, and
  /// the page may be used after the suggestion is closed.
  suggested,

  /// The build is below the service's forced version: the business entries
  /// stay blocked until a newer build is in use.
  forced,
}

/// Reads a dotted version such as `1.2.3` into numbers that can be compared
/// against each other. A tail that is missing counts as zeros. `null` when it
/// is not a version this build can read: every segment must be digits, and no
/// segment may run past what an integer of this build holds — a threshold the
/// service sent that nobody can place is a threshold that gates nobody, not
/// one that throws.
List<int>? tryParseVersion(String version) {
  final segments = <int>[];
  for (final segment in version.split('.')) {
    if (!RegExp(r'^\d+$').hasMatch(segment)) return null;
    final number = int.tryParse(segment);
    // Every digit run reads as a number except one too long for an integer
    // of this build; that, too, is a version this build cannot read.
    if (number == null) return null;
    segments.add(number);
  }
  return segments;
}

int _compare(List<int> a, List<int> b) {
  for (var i = 0; i < a.length || i < b.length; i++) {
    final left = i < a.length ? a[i] : 0;
    final right = i < b.length ? b[i] : 0;
    if (left != right) return left.compareTo(right);
  }
  return 0;
}

/// Puts two dotted versions in order: negative when [a] is older, positive
/// when it is newer, zero when they are the same version. Throws
/// [FormatException] when either cannot be read.
int compareVersions(String a, String b) {
  final left = tryParseVersion(a);
  final right = tryParseVersion(b);
  if (left == null || right == null) {
    throw FormatException('Not a dotted version: "${left == null ? a : b}"');
  }
  return _compare(left, right);
}

/// What the service's config demands of [current]. The thresholds come from
/// the config the service sent, never from here.
///
/// A threshold this build cannot read restricts nobody: standing in front of
/// an update wall because the service sent a value this build cannot parse
/// would lock everybody out for nothing. The same holds for a build whose own
/// version cannot be read. `0.0.0`, the contract's "no restriction yet",
/// restricts nobody on its own, being below every version.
UpdateVerdict updateVerdict({
  required String current,
  required String minVersion,
  required String forceUpdateVersion,
}) {
  final build = tryParseVersion(current);
  if (build == null) return UpdateVerdict.none;
  final forced = tryParseVersion(forceUpdateVersion);
  if (forced != null && _compare(build, forced) < 0) {
    return UpdateVerdict.forced;
  }
  final min = tryParseVersion(minVersion);
  if (min != null && _compare(build, min) < 0) return UpdateVerdict.suggested;
  return UpdateVerdict.none;
}
