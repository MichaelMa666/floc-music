import 'package:dio/dio.dart';

import '../../types.dart';

/// 网易云 (wy) lyric endpoint.
///
/// Uses the public GET endpoint instead of the EAPI POST flow we tried
/// before — same payload, no crypto, no signing, no auth quirks. Returns
/// `{ code, lrc: {lyric}, tlyric: {lyric}, romalrc: {lyric} }`.
///
/// `lv=-1, kv=-1, tv=-1` asks the server to send every version it has;
/// previously we sent 0 which silently suppressed the lyric field on some
/// tracks.
class WyLyric {
  static const _endpoint = 'https://music.163.com/api/song/lyric';

  final Dio _dio;
  const WyLyric(this._dio);

  Future<LyricInfo> getLyric(MusicInfo info, {CancelToken? cancel}) async {
    try {
      final resp = await _dio.getUri<Map<String, dynamic>>(
        Uri.parse(_endpoint).replace(
          queryParameters: {
            'id': info.meta.songId,
            'lv': '-1',
            'kv': '-1',
            'tv': '-1',
            'rv': '-1',
          },
        ),
        options: Options(
          headers: const {
            'Referer': 'https://music.163.com/',
            'User-Agent':
                'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) '
                'AppleWebKit/537.36 (KHTML, like Gecko) '
                'Chrome/120.0.0.0 Safari/537.36',
          },
        ),
        cancelToken: cancel,
      );
      final body = resp.data;
      if (body == null || (body['code'] as num?)?.toInt() != 200) {
        return LyricInfo.empty;
      }
      final lyric = _readLyric(body['lrc']);
      if (lyric.isEmpty) return LyricInfo.empty;
      return LyricInfo(
        lyric: _fixColonDecimal(lyric),
        tlyric: _nonEmpty(_fixColonDecimal(_readLyric(body['tlyric']))),
        rlyric: _nonEmpty(_fixColonDecimal(_readLyric(body['romalrc']))),
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return LyricInfo.empty;
    } catch (_) {
      return LyricInfo.empty;
    }
  }

  String _readLyric(Object? raw) {
    if (raw is Map) {
      final v = raw['lyric'];
      return v?.toString() ?? '';
    }
    return '';
  }

  String? _nonEmpty(String s) => s.isEmpty ? null : s;

  /// wy occasionally emits `[mm:ss:ms]` with a `:` subsecond separator — our
  /// LRC parser accepts both, but standard renderers expect `[mm:ss.ms]`.
  /// Mirrors lx `fixTimeLabel`.
  String _fixColonDecimal(String lrc) {
    return lrc.replaceAllMapped(
      RegExp(r'\[(\d{2}:\d{2}):(\d{2,3})\]'),
      (m) => '[${m.group(1)}.${m.group(2)}]',
    );
  }
}
