import 'package:dio/dio.dart';

import '../../types.dart';
import 'crypto.dart';

/// 网易云 (wy) lyric endpoint. EAPI-signed POST.
///
/// Mirrors lx-music `src/utils/musicSdk/wy/lyric.js` but keeps it simple:
/// we ship the plain LRC from body.lrc.lyric plus the translation
/// (body.tlyric.lyric) and romanization (body.romalrc.lyric). The per-word
/// `yrc` (逐字) format is not parsed here — M5 scope is per-line.
class WyLyric {
  static const _eapiUrl = '/api/song/lyric/v1';
  static const _postUrl = 'https://interface3.music.163.com/eapi/song/lyric/v1';

  final Dio _dio;
  const WyLyric(this._dio);

  Future<LyricInfo> getLyric(MusicInfo info, {CancelToken? cancel}) async {
    try {
      final payload = {
        'id': info.meta.songId,
        'cp': false,
        'tv': 0,
        'lv': 0,
        'rv': 0,
        'kv': 0,
        'yv': 0,
        'ytv': 0,
        'yrv': 0,
      };
      final form = eapiForm(_eapiUrl, payload);
      final resp = await _dio.postUri<Map<String, dynamic>>(
        Uri.parse(_postUrl),
        data: form,
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          headers: const {
            'User-Agent':
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36',
            'origin': 'https://music.163.com',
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
