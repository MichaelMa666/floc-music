/// 网易云 (wy) API encryption.
///
/// Mirrors lx-music `src/utils/musicSdk/wy/utils/crypto.js` (eapi + weapi).
/// linuxapi is not used by anything we port and is omitted.
///
/// ## eapi (used by musicSearch / lyric)
///   digest  = md5('nobody' + url + 'use' + payload + 'md5forencrypt')
///   data    = url + '-36cd479b6b5-' + payload + '-36cd479b6b5-' + digest
///   params  = AES-128-ECB-PKCS7(data, key=eapiKey).hex.upper()
///
/// ## weapi (used by tipSearch)
///   secret    = 16 random digits
///   step1     = AES-128-CBC-PKCS7(JSON(payload), presetKey='0CoJUm6Qyw8W8jud')
///   params    = AES-128-CBC-PKCS7(base64(step1), secret)
///   encSecKey = RSA/ECB/NoPadding(reverse(secret) left-padded to 128 bytes,
///                                  publicKey)  -> hex
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:pointycastle/asymmetric/api.dart';
import 'package:pointycastle/asymmetric/rsa.dart';
import 'package:pointycastle/api.dart' show PublicKeyParameter;

// ---- eapi --------------------------------------------------------------
final enc.Key _eapiKey = enc.Key.fromUtf8('e82ckenh8dichen8');
final enc.IV _zeroIv = enc.IV.fromLength(16);
final enc.Encrypter _eapiEncrypter =
    enc.Encrypter(enc.AES(_eapiKey, mode: enc.AESMode.ecb, padding: 'PKCS7'));

/// Return `{'params': '<HEX>'}` body ready to be posted as a form.
Map<String, String> eapiForm(String url, Object? payload) {
  final text = payload is String ? payload : jsonEncode(payload);
  final message = 'nobody${url}use${text}md5forencrypt';
  final digest = md5.convert(utf8.encode(message)).toString();
  final data = '$url-36cd479b6b5-$text-36cd479b6b5-$digest';
  final encrypted = _eapiEncrypter.encryptBytes(utf8.encode(data), iv: _zeroIv);
  return {'params': _hexUpper(encrypted.bytes)};
}

// ---- weapi -------------------------------------------------------------
const String _wyIvAscii = '0102030405060708';
const String _wyPresetKeyAscii = '0CoJUm6Qyw8W8jud';

/// 16-digit ASCII strings only. The 1024-bit public key is baked in from
/// lx-music `wy/utils/crypto.js`.
const String _wyPublicKeyPem =
    '-----BEGIN PUBLIC KEY-----\n'
    'MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDgtQn2JZ34ZC28NWYpAUd98iZ3'
    '7BUrX/aKzmFbt7clFSs6sXqHauqKWqdtLkF2KexO40H1YTX8z2lSgBBOAxLsvakl'
    'V8k4cBFK9snQXE9/DDaFt6Rr7iVZMldczhC0JNgTz+SHXT6CBHuX3e9SdB1Ua44o'
    'ncaTWz7OBGLbCiK45wIDAQAB\n'
    '-----END PUBLIC KEY-----';

final enc.IV _wyIv = enc.IV(Uint8List.fromList(utf8.encode(_wyIvAscii)));
final enc.Encrypter _wyPresetEncrypter = enc.Encrypter(
  enc.AES(
    enc.Key(Uint8List.fromList(utf8.encode(_wyPresetKeyAscii))),
    mode: enc.AESMode.cbc,
    padding: 'PKCS7',
  ),
);
final RSAPublicKey _wyRsaPublicKey =
    enc.RSAKeyParser().parse(_wyPublicKeyPem) as RSAPublicKey;

/// Build `{'params': '...', 'encSecKey': '...'}` for a weapi POST body.
/// [secret] is exposed for tests; production callers leave it null so a
/// cryptographically-random 16-digit string is generated.
Map<String, String> weapiForm(Object? payload, {String? secret, Random? random}) {
  final text = payload is String ? payload : jsonEncode(payload);

  // Round 1: AES-CBC-PKCS7 with the fixed preset key.
  final step1 = _wyPresetEncrypter.encryptBytes(utf8.encode(text), iv: _wyIv);

  // Round 2: AES-CBC-PKCS7 with a random 16-digit ASCII key; input is the
  // base64 ASCII of step1's bytes (mirror lx's double-wrap quirk).
  final secretKey = secret ?? _random16Digits(random ?? Random.secure());
  if (secretKey.length != 16) {
    throw ArgumentError('weapi secret must be exactly 16 chars, got ${secretKey.length}');
  }
  final step2Encrypter = enc.Encrypter(
    enc.AES(
      enc.Key(Uint8List.fromList(utf8.encode(secretKey))),
      mode: enc.AESMode.cbc,
      padding: 'PKCS7',
    ),
  );
  final step1AsciiB64 = base64.encode(step1.bytes);
  final step2 = step2Encrypter.encryptBytes(
    utf8.encode(step1AsciiB64),
    iv: _wyIv,
  );

  return {
    'params': base64.encode(step2.bytes),
    'encSecKey': _rsaNoPadHex(secretKey),
  };
}

String _random16Digits(Random rng) {
  final sb = StringBuffer();
  for (var i = 0; i < 16; i++) {
    sb.write(rng.nextInt(10));
  }
  return sb.toString();
}

/// RSA-NoPadding encrypt `reverse(secret)` left-padded to 128 bytes.
/// Mirrors `rsaEncrypt` in lx wy/utils/crypto.js.
String _rsaNoPadHex(String secret) {
  final secretBytes = utf8.encode(secret);
  final reversed = secretBytes.reversed.toList();
  final padded = Uint8List(128);
  // Leave leading bytes as 0x00 ("pre-pad" the reversed secret to 128 bytes).
  padded.setRange(128 - reversed.length, 128, reversed);

  final engine = RSAEngine()
    ..init(true, PublicKeyParameter<RSAPublicKey>(_wyRsaPublicKey));
  final encrypted = engine.process(padded);
  return _hexUpper(encrypted);
}

String _hexUpper(List<int> bytes) {
  const chars = '0123456789ABCDEF';
  final sb = StringBuffer();
  for (final b in bytes) {
    sb.write(chars[(b >> 4) & 0xF]);
    sb.write(chars[b & 0xF]);
  }
  return sb.toString();
}
