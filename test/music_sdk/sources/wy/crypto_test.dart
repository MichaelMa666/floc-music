import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/wy/crypto.dart';

void main() {
  group('eapiForm', () {
    test('params is uppercase hex and a multiple of 32 chars (block size)', () {
      final form = eapiForm('/api/test', {'keyword': 'hello'});
      final params = form['params']!;
      expect(params, matches(RegExp(r'^[0-9A-F]+$')));
      // AES-128 block is 16 bytes = 32 hex chars; PKCS7-padded output is
      // always a whole number of blocks.
      expect(params.length % 32, 0);
    });

    test('deterministic: same inputs → same params', () {
      final a = eapiForm('/api/x', {'k': 1});
      final b = eapiForm('/api/x', {'k': 1});
      expect(a['params'], b['params']);
    });

    test('different url → different params', () {
      final a = eapiForm('/api/a', {'k': 1});
      final b = eapiForm('/api/b', {'k': 1});
      expect(a['params'], isNot(b['params']));
    });

    test('different payload → different params', () {
      final a = eapiForm('/api/x', {'k': 1});
      final b = eapiForm('/api/x', {'k': 2});
      expect(a['params'], isNot(b['params']));
    });

    test('accepts pre-serialized string payload', () {
      final form = eapiForm('/api/x', '{"k":1}');
      expect(form['params'], isNotEmpty);
    });

    test('output length reflects plaintext length (sanity)', () {
      // Plaintext: `url + '-36cd479b6b5-' + text + '-36cd479b6b5-' + md5hex`
      // Longer texts → more blocks → more hex.
      final short = eapiForm('/api/x', {'k': 'a'});
      final long = eapiForm('/api/x', {'k': 'a' * 500});
      expect(long['params']!.length, greaterThan(short['params']!.length));
    });
  });
}
