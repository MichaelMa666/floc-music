/// String normalization used by [findMusic].
///
/// Mirrors lx-music `src/utils/musicSdk/index.js:78-115`:
///   - `filterStr(s)`    drop whitespace + a specific punctuation set, lowercase
///   - `sortSingle(s)`   split on `、&;；/,，|`, sort, re-join with `、`
///
/// These are pure string helpers — no network, no IO. Safe to import anywhere
/// inside `music_sdk/`.
library;

/// Characters lx strips before comparison. Regex is compiled once at top level
/// because findMusic runs it against every candidate from every source.
final RegExp _junkChars = RegExp(
  r"[\s'.,，&" '"' r"、()（）`~\-<>|/\[\]!！]",
);

final RegExp _singerSplitter = RegExp(r'[、&;；/,，|]');

/// Drop whitespace + punctuation, lowercase.
/// Non-string input is coerced to `String.toString()` like lx does.
String filterStr(Object? raw) {
  if (raw == null) return '';
  final s = raw is String ? raw : raw.toString();
  return s.replaceAll(_junkChars, '').toLowerCase();
}

/// Sort multi-singer string alphabetically so `"陶喆、周杰伦"` and
/// `"周杰伦&陶喆"` collapse to the same canonical form.
String sortSingers(String? singer) {
  if (singer == null || singer.isEmpty) return '';
  if (!_singerSplitter.hasMatch(singer)) return singer;
  final parts = singer.split(_singerSplitter).toList()
    ..removeWhere((p) => p.isEmpty)
    ..sort();
  return parts.join('、');
}
