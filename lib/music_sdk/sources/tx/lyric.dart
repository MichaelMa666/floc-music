import 'dart:convert';

import 'package:dio/dio.dart';

import '../../internal/format.dart';
import '../../types.dart';

/// QQ 音乐 (tx) lyric endpoint.
///
/// Mirrors lx-music `src/utils/musicSdk/tx/lyric.js`. Body returns
/// `{code, lyric, trans}`, both lyric fields are base64-encoded UTF-8 LRC.
class TxLyric {
  static const _endpoint = 'https://c.y.qq.com/lyric/fcgi-bin/fcg_query_lyric_new.fcg';

  final Dio _dio;
  const TxLyric(this._dio);

  Future<LyricInfo> getLyric(MusicInfo info, {CancelToken? cancel}) async {
    try {
      final resp = await _dio.getUri<Map<String, dynamic>>(
        Uri.parse(_endpoint).replace(
          queryParameters: {
            'songmid': info.meta.songId,
            'g_tk': '5381',
            'loginUin': '0',
            'hostUin': '0',
            'format': 'json',
            'inCharset': 'utf8',
            'outCharset': 'utf-8',
            'platform': 'yqq',
          },
        ),
        options: Options(
          headers: const {
            'Referer': 'https://y.qq.com/portal/player.html',
          },
        ),
        cancelToken: cancel,
      );
      final body = resp.data;
      if (body == null) return LyricInfo.empty;
      if ((body['code'] as num?)?.toInt() != 0) return LyricInfo.empty;
      final lyric = _decode(body['lyric']?.toString());
      final trans = _decode(body['trans']?.toString());
      if (lyric.isEmpty) return LyricInfo.empty;
      return LyricInfo(
        lyric: decodeName(lyric),
        tlyric: trans.isEmpty ? null : decodeName(trans),
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return LyricInfo.empty;
    } catch (_) {
      return LyricInfo.empty;
    }
  }

  String _decode(String? base64Lyric) {
    if (base64Lyric == null || base64Lyric.isEmpty) return '';
    try {
      return utf8.decode(base64.decode(base64Lyric));
    } catch (_) {
      return '';
    }
  }
}
