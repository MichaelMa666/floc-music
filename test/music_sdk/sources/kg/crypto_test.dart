import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/kg/crypto.dart';

// Same 16-byte key as in `kg/crypto.dart`, inlined so a regression in the
// source's constant is caught by this test (don't want the round-trip to
// silently "match" against a broken key).
const _krcKey = [
  0x40, 0x47, 0x61, 0x77, 0x5e, 0x32, 0x74, 0x47,
  0x51, 0x36, 0x31, 0x2d, 0xce, 0xd2, 0x6e, 0x69,
];

String _encodeKrc(String plaintext) {
  final compressed = const ZLibEncoder().encode(utf8.encode(plaintext));
  final xored = Uint8List(compressed.length);
  for (var i = 0; i < compressed.length; i++) {
    xored[i] = compressed[i] ^ _krcKey[i % 16];
  }
  // Real payloads start with a 4-byte magic ("krc1"). decodeKrcLyric drops
  // the first 4 bytes regardless; anything will do here.
  final withHeader = Uint8List(xored.length + 4);
  withHeader.setRange(0, 4, [0x6b, 0x72, 0x63, 0x31]);
  withHeader.setRange(4, withHeader.length, xored);
  return base64.encode(withHeader);
}

String _md5Hex(String s) => md5.convert(utf8.encode(s)).toString();

void main() {
  group('decodeKrcLyric', () {
    test('round-trips plaintext through base64+xor+zlib', () {
      const plaintext =
          '[id:\$abc]\n[ti:歌曲]\n[100,5000]<0,300,0>哈<300,250,0>喽';
      expect(decodeKrcLyric(_encodeKrc(plaintext)), plaintext);
    });

    test('handles UTF-8 multibyte content end-to-end', () {
      const plaintext = '中文日本語한국어';
      expect(decodeKrcLyric(_encodeKrc(plaintext)), plaintext);
    });

    test('rejects empty input', () {
      expect(() => decodeKrcLyric(''), throwsFormatException);
    });

    test('rejects payload shorter than the 4-byte header', () {
      final tiny = base64.encode([0, 1, 2]);
      expect(() => decodeKrcLyric(tiny), throwsFormatException);
    });
  });

  group('signatureParams', () {
    const androidKey = 'OIlwieks28dk2k092lksi2UIkp';
    const webKey = 'NVPh5oo715z5DIWAeQlhMDsWXXQV4hwt';

    test('sorts params alphabetically before hashing', () {
      expect(signatureParams('b=2&a=1'), signatureParams('a=1&b=2'));
    });

    test('default (android) uses the android keyparam', () {
      final expected = _md5Hex('${androidKey}a=1b=2$androidKey');
      expect(signatureParams('a=1&b=2'), expected);
    });

    test('platform=web swaps in the web keyparam', () {
      final expected = _md5Hex('${webKey}a=1$webKey');
      expect(signatureParams('a=1', platform: 'web'), expected);
    });

    test('body is inserted between sorted params and the trailing key', () {
      const body = '{"x":1}';
      final expected = _md5Hex('${androidKey}a=1$body$androidKey');
      expect(signatureParams('a=1', body: '{"x":1}'), expected);
    });
  });
}
