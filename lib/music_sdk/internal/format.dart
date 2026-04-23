/// Shared formatting / decoding helpers used by every source.
///
/// Mirrors the small utilities scattered across lx-music-mobile:
///   - `decodeName`         lx: src/utils/index.ts:197 (HTML entity decode, via `he`)
///   - `formatSingerName`   lx: src/utils/musicSdk/utils.js:31
///   - `sizeFormate`        lx: src/utils/common.ts:11
library;

/// Decode HTML entities on a raw song/singer/album string.
///
/// lx uses the `he` package (full HTML5 entity table). We only cover the
/// entities that actually show up in music-source responses: numeric refs
/// (`&#39;`, `&#x27;`) and the five named XML/HTML ones. More can be added
/// if a real-world response surfaces anything else — better than shipping a
/// 30 KB entity table.
String decodeName(String? str) {
  if (str == null || str.isEmpty) return '';
  return str.replaceAllMapped(
    RegExp(r'&(#x[0-9a-fA-F]+|#[0-9]+|amp|lt|gt|quot|apos|nbsp);'),
    (m) {
      final token = m.group(1)!;
      if (token.startsWith('#x') || token.startsWith('#X')) {
        final code = int.tryParse(token.substring(2), radix: 16);
        return code == null ? m.group(0)! : String.fromCharCode(code);
      }
      if (token.startsWith('#')) {
        final code = int.tryParse(token.substring(1));
        return code == null ? m.group(0)! : String.fromCharCode(code);
      }
      return switch (token) {
        'amp' => '&',
        'lt' => '<',
        'gt' => '>',
        'quot' => '"',
        'apos' => "'",
        'nbsp' => ' ',
        _ => m.group(0)!,
      };
    },
  );
}

/// Format a list of singer objects to a single string.
///
/// - If [raw] is a `List`, pull `nameKey` from each map entry (skipping
///   falsy values) and join with [join].
/// - Otherwise, coerce to string and HTML-decode.
String formatSingerName(
  Object? raw, {
  String nameKey = 'name',
  String join = '、',
}) {
  if (raw is List) {
    final names = <String>[];
    for (final item in raw) {
      if (item is Map) {
        final name = item[nameKey];
        if (name == null) continue;
        final s = name.toString();
        if (s.isEmpty) continue;
        names.add(s);
      }
    }
    return decodeName(names.join(join));
  }
  return decodeName(raw?.toString() ?? '');
}

/// Format a byte count like `sizeFormate` in lx: `3.56 MB`, `642.00 KB`, etc.
String sizeFormate(num? size) {
  if (size == null || size == 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = size.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit += 1;
  }
  return '${value.toStringAsFixed(2)} ${units[unit]}';
}

/// Build a `Duration?` from a raw seconds value (`Duration` in kg / `duration`
/// elsewhere). Returns null when the source reports 0 — lx renders that as
/// `'--/--'`, we keep it null so downstream matching can tell "unknown".
Duration? durationFromSeconds(Object? raw) {
  if (raw == null) return null;
  final n = raw is num ? raw : num.tryParse(raw.toString());
  if (n == null || n <= 0) return null;
  return Duration(seconds: n.toInt());
}
