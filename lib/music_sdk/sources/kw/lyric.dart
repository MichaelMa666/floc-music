import 'package:dio/dio.dart';

import '../../internal/format.dart';
import '../../types.dart';

/// 酷我 (kw) lyric endpoint.
///
/// We use the JSON `newh5/singles/songinfoandlrc` API (UTF-8, plain LRC)
/// instead of lx's binary+GB18030+XOR path in `kw/lyric.js`. The latest
/// lx implementation needs iconv-lite to decode GB18030, which would add
/// ~100KB of lookup tables to the Dart side for marginal gain.
///
/// Response shape:
///   {data: {songinfo: {songName, artist, album}, lrclist: [{time, lineLyric}]}}
/// where `time` is seconds (float or string).
class KwLyric {
  static const _endpoint = 'http://m.kuwo.cn/newh5/singles/songinfoandlrc';

  final Dio _dio;
  const KwLyric(this._dio);

  Future<LyricInfo> getLyric(MusicInfo info, {CancelToken? cancel}) async {
    try {
      final resp = await _dio.getUri<Map<String, dynamic>>(
        Uri.parse(_endpoint).replace(
          queryParameters: {'musicId': info.meta.songId},
        ),
        options: Options(
          headers: const {
            // Kuwo's mobile JSON endpoints 403 without a same-origin Referer
            // and a mobile-ish UA.
            'Referer': 'http://m.kuwo.cn/',
            'User-Agent':
                'Mozilla/5.0 (iPhone; CPU iPhone OS 13_2_3 like Mac OS X) '
                'AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148',
          },
        ),
        cancelToken: cancel,
      );
      final body = resp.data;
      if (body == null) return LyricInfo.empty;
      final data = body['data'];
      if (data is! Map) return LyricInfo.empty;
      final lrcList = data['lrclist'];
      if (lrcList is! List || lrcList.isEmpty) return LyricInfo.empty;

      final buf = StringBuffer();
      for (final item in lrcList) {
        if (item is! Map) continue;
        final t = item['time'];
        final secs = t is num ? t.toDouble() : double.tryParse(t.toString());
        if (secs == null) continue;
        final text = item['lineLyric']?.toString() ?? '';
        buf.writeln('[${_formatTimestamp(secs)}]${decodeName(text)}');
      }
      final lyric = buf.toString();
      if (lyric.trim().isEmpty) return LyricInfo.empty;
      return LyricInfo(lyric: lyric);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return LyricInfo.empty;
    } catch (_) {
      return LyricInfo.empty;
    }
  }

  String _formatTimestamp(double seconds) {
    final totalMs = (seconds * 1000).round();
    final m = (totalMs ~/ 60000).toString().padLeft(2, '0');
    final s = ((totalMs ~/ 1000) % 60).toString().padLeft(2, '0');
    final ms = (totalMs % 1000).toString().padLeft(3, '0');
    return '$m:$s.$ms';
  }
}
