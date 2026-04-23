import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/wy/crypto.dart';

void main() {
  group('weapiForm', () {
    test('both fields are non-empty, params is base64, encSecKey is 256-char hex', () {
      final form = weapiForm({'s': 'hello'}, secret: '1234567890123456');
      final params = form['params']!;
      final encSecKey = form['encSecKey']!;
      expect(() => base64.decode(params), returnsNormally);
      expect(params, isNotEmpty);
      // RSA 1024 → 128-byte output → 256 hex chars, uppercase.
      expect(encSecKey, matches(RegExp(r'^[0-9A-F]{256}$')));
    });

    test('deterministic when secret is fixed', () {
      final a = weapiForm({'s': 'x'}, secret: '0000000000000000');
      final b = weapiForm({'s': 'x'}, secret: '0000000000000000');
      expect(a['params'], b['params']);
      expect(a['encSecKey'], b['encSecKey']);
    });

    test('different secret → different encSecKey (different params too)', () {
      final a = weapiForm({'s': 'x'}, secret: '0000000000000000');
      final b = weapiForm({'s': 'x'}, secret: '1111111111111111');
      expect(a['params'], isNot(b['params']));
      expect(a['encSecKey'], isNot(b['encSecKey']));
    });

    test('different payload → different params (same secret)', () {
      final a = weapiForm({'s': 'a'}, secret: '0000000000000000');
      final b = weapiForm({'s': 'b'}, secret: '0000000000000000');
      expect(a['params'], isNot(b['params']));
      expect(a['encSecKey'], b['encSecKey']); // encSecKey only depends on secret
    });

    test('accepts pre-serialized JSON string', () {
      final form = weapiForm('{"s":"x"}', secret: '0000000000000000');
      expect(form['params'], isNotEmpty);
    });

    test('throws if secret length is not 16', () {
      expect(
        () => weapiForm({'s': 'x'}, secret: '123'),
        throwsArgumentError,
      );
    });

    test('params length is a base64 of a 16-byte-multiple ciphertext', () {
      // With PKCS7 on a 16-byte block cipher, ciphertext length is always a
      // multiple of 16 bytes. base64 of a 16N byte string is a non-trivial
      // length but decodes back to 16N.
      final form = weapiForm({'s': 'hello'}, secret: '0000000000000000');
      final bytes = base64.decode(form['params']!);
      expect(bytes.length % 16, 0);
    });
  });
}
