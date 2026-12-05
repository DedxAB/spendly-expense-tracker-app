/// Lightweight semantic-version helpers used by the in-app update check.
///
/// Release tags can arrive as `1.9.0`, `v1.9.0`, or inside a title such as
/// `Spendly v1.9.0`, so the helpers intentionally ignore prefixes, build
/// metadata (`+12`), and pre-release suffixes (`-beta.1`).
class AppVersion {
  const AppVersion._();

  /// Extracts the first dotted version number from [raw].
  ///
  /// Returns `null` when [raw] contains no usable number.
  static String? extract(String? raw) {
    if (raw == null) return null;
    final match = RegExp(r'\d+(?:\.\d+){0,3}').firstMatch(raw);
    return match?.group(0);
  }

  /// Compares two version strings.
  ///
  /// Returns a negative number when [a] is older than [b], `0` when they are
  /// equal, and a positive number when [a] is newer than [b].
  static int compare(String a, String b) {
    final left = _parts(a);
    final right = _parts(b);
    for (var i = 0; i < left.length; i++) {
      final diff = left[i].compareTo(right[i]);
      if (diff != 0) return diff;
    }
    return 0;
  }

  /// Whether [candidate] is a newer release than [current].
  static bool isNewer(String candidate, String current) =>
      compare(candidate, current) > 0;

  static List<int> _parts(String raw) {
    final normalized = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
    final core = normalized.split('+').first.split('-').first;
    final segments = core.split('.');
    return List<int>.generate(3, (index) {
      if (index >= segments.length) return 0;
      final match = RegExp(r'\d+').firstMatch(segments[index]);
      return match == null ? 0 : int.parse(match.group(0)!);
    });
  }
}
