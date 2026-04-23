import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/tx/crypto.dart';

// Independent re-implementation of zzcSign from lx's spec, so the unit tests
// don't tautologically call the port and compare to itself.
const _p1 = [23, 14, 6, 36, 16, 40, 7, 19];
const _p2 = [16, 1, 32, 12, 19, 27, 8, 5];
const _scramble = [
  89, 39, 179, 150, 218, 82, 58, 252, 177, 52,
  186, 123, 120, 64, 242, 133, 143, 161, 121, 179,
];

String _refZzcSign(String text) {
  final hash = sha1.convert(utf8.encode(text)).toString();
  // lx's PART_1_INDEXES contains 40, which is out of bounds for a 40-char
  // SHA1 hex. In JS `hash[40]` is undefined → silently dropped by `join('')`.
  // Mirror that behavior rather than crashing.
  String pick(List<int> idxs) {
    final sb = StringBuffer();
    for (final i in idxs) {
      if (i < hash.length) sb.write(hash[i]);
    }
    return sb.toString();
  }

  final p1 = pick(_p1);
  final p2 = pick(_p2);
  final xored = <int>[
    for (var i = 0; i < _scramble.length; i++)
      _scramble[i] ^ int.parse(hash.substring(i * 2, i * 2 + 2), radix: 16),
  ];
  final b64 = base64.encode(xored).replaceAll(RegExp(r'[\\/+=]'), '');
  return 'zzc$p1$b64$p2'.toLowerCase();
}

void main() {
  test('matches reference implementation on fixed inputs', () {
    for (final input in [
      '{}',
      'hello',
      '{"query":"周杰伦"}',
      'a' * 1000,
    ]) {
      expect(zzcSign(input), _refZzcSign(input), reason: 'input=$input');
    }
  });

  test('output starts with "zzc" and is lowercase', () {
    final s = zzcSign('{"x":1}');
    expect(s.startsWith('zzc'), isTrue);
    expect(s, s.toLowerCase());
  });

  test('output never contains stripped chars \\ / + =', () {
    final s = zzcSign('{"q":"abc"}');
    expect(s.contains('\\'), isFalse);
    expect(s.contains('/'), isFalse);
    expect(s.contains('+'), isFalse);
    expect(s.contains('='), isFalse);
  });

  test('deterministic: same input → same output', () {
    expect(zzcSign('abc'), zzcSign('abc'));
  });
}
