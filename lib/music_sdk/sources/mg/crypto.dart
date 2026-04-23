import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Signing material for migu's `jadeite.migu.cn` v3 search endpoint.
///
/// Mirrors lx-music `src/utils/musicSdk/mg/musicSearch.js:createSignature`.
class MgSignature {
  static const _deviceId = '963B7AA0D21511ED807EE5846EC87D20';
  static const _signatureMd5 = '6cdc72a439cef99a3418d2a78aa28c73';
  static const _appSalt = 'yyapp2d16148780a1dcc7408e06336b98cfd50';

  final String sign;
  final String deviceId;
  final String timestamp;

  const MgSignature._({
    required this.sign,
    required this.deviceId,
    required this.timestamp,
  });

  /// Build `{sign, deviceId, timestamp}` for a given query string.
  factory MgSignature.forSearch(String query, {DateTime? now}) {
    final ts = (now ?? DateTime.now()).millisecondsSinceEpoch.toString();
    final raw = '$query$_signatureMd5$_appSalt$_deviceId$ts';
    final sign = md5.convert(utf8.encode(raw)).toString();
    return MgSignature._(sign: sign, deviceId: _deviceId, timestamp: ts);
  }
}
