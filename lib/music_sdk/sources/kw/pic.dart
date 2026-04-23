import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../types.dart';

/// kw cover-art fetcher. Mirrors lx-music `src/utils/musicSdk/kw/pic.js`.
///
/// Endpoint: `GET http://artistpicserver.kuwo.cn/pic.web?corp=kuwo&type=big_artist_pic&pictype=url&content=list&id={songId}`
/// Response: a plain-text URL (`http://image.kuwo.cn/...jpg`) or empty.
class KwPic {
  static const _endpoint = 'http://artistpicserver.kuwo.cn/pic.web';

  final Dio _dio;
  const KwPic(this._dio);

  Future<String?> getPic(
    MusicInfo info, {
    CancelToken? cancel,
  }) async {
    try {
      final resp = await _dio.getUri<String>(
        Uri.parse(_endpoint).replace(
          queryParameters: {
            'corp': 'kuwo',
            'type': 'big_artist_pic',
            'pictype': 'url',
            'content': 'list',
            'id': info.meta.songId,
          },
        ),
        options: Options(responseType: ResponseType.plain),
        cancelToken: cancel,
      );
      final raw = resp.data;
      final body = raw?.trim();
      if (kDebugMode) {
        final preview = body == null
            ? '(null)'
            : (body.length > 140 ? '${body.substring(0, 140)}…' : body);
        debugPrint(
          '[kw/pic] ${info.name} id=${info.meta.songId} '
          'status=${resp.statusCode} → $preview',
        );
      }
      if (body == null || body.isEmpty) return null;
      final firstHttp = body.indexOf('http');
      if (firstHttp < 0) return null;
      // trim trailing whitespace / extra chars (sometimes the server returns
      // `url\n` or CSS-wrapped text)
      final urlEnd = body.indexOf(RegExp(r'[\s"<]'), firstHttp);
      final url = urlEnd < 0
          ? body.substring(firstHttp)
          : body.substring(firstHttp, urlEnd);
      return url.isEmpty ? null : url;
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      if (kDebugMode) {
        debugPrint('[kw/pic] dio error for ${info.name}: ${e.message}');
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[kw/pic] unexpected error for ${info.name}: $e');
      }
      return null;
    }
  }
}
