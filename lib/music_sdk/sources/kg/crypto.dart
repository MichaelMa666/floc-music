import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

/// KRC (酷狗逐字歌词) decryption key.
///
/// Source: lx-music `src/utils/musicSdk/kg/util.js:7` (which in turn points to
/// https://github.com/lyswhut/lx-music-desktop/issues/296#issuecomment-683285784).
const List<int> _krcKey = [
  0x40, 0x47, 0x61, 0x77, 0x5e, 0x32, 0x74, 0x47,
  0x51, 0x36, 0x31, 0x2d, 0xce, 0xd2, 0x6e, 0x69,
];

/// Decrypt a KRC lyric payload. Pipeline: base64 → drop first 4 bytes →
/// XOR with the 16-byte key (mod-16 cycling) → zlib inflate → UTF-8 string.
///
/// Mirrors lx-music `src/utils/musicSdk/kg/util.js:decodeLyric`.
String decodeKrcLyric(String base64Payload) {
  if (base64Payload.isEmpty) {
    throw const FormatException('empty krc payload');
  }
  final decoded = base64.decode(base64Payload);
  if (decoded.length <= 4) {
    throw const FormatException('krc payload too short');
  }
  final body = Uint8List.fromList(decoded.sublist(4));
  for (var i = 0; i < body.length; i++) {
    body[i] = body[i] ^ _krcKey[i % 16];
  }
  final inflated = const ZLibDecoder().decodeBytes(body);
  return utf8.decode(inflated);
}

/// KG signature used on private APIs (not needed for songsearch_v2 / the
/// public lyric endpoint). Exposed so future KG endpoints can reuse it.
///
/// Mirrors lx-music `src/utils/musicSdk/kg/util.js:signatureParams`.
String signatureParams(
  String params, {
  String platform = 'android',
  String body = '',
}) {
  final keyParam = platform == 'web'
      ? 'NVPh5oo715z5DIWAeQlhMDsWXXQV4hwt'
      : 'OIlwieks28dk2k092lksi2UIkp';
  final parts = params.split('&')..sort();
  final raw = '$keyParam${parts.join()}$body$keyParam';
  return md5.convert(utf8.encode(raw)).toString();
}
