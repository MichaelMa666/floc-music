/// QQ music's `zzcSign` signature, required by the unified `u.y.qq.com/cgi-bin/
/// musics.fcg` endpoint.
///
/// Mirrors lx-music `src/utils/musicSdk/tx/utils/crypto.js`.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

const _part1Indexes = [23, 14, 6, 36, 16, 40, 7, 19];
const _part2Indexes = [16, 1, 32, 12, 19, 27, 8, 5];
const _scrambleValues = [
  89, 39, 179, 150, 218, 82, 58, 252, 177, 52,
  186, 123, 120, 64, 242, 133, 143, 161, 121, 179,
];

/// Build the `zzc...` sign string for [text] (usually `JSON.stringify(data)`).
///
/// Layout: `zzc<part1><base64(xor)><part2>`, all lowercase, stripped of `\/+=`.
String zzcSign(String text) {
  final hash = sha1.convert(utf8.encode(text)).toString(); // 40-char hex
  final part1 = _pick(hash, _part1Indexes);
  final part2 = _pick(hash, _part2Indexes);
  final xored = <int>[
    for (var i = 0; i < _scrambleValues.length; i++)
      _scrambleValues[i] ^
          int.parse(hash.substring(i * 2, i * 2 + 2), radix: 16),
  ];
  final b64 = base64.encode(xored).replaceAll(RegExp(r'[\\/+=]'), '');
  return 'zzc$part1$b64$part2'.toLowerCase();
}

String _pick(String hash, List<int> indexes) {
  final sb = StringBuffer();
  for (final i in indexes) {
    if (i < hash.length) sb.write(hash[i]);
  }
  return sb.toString();
}
