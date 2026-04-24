import 'package:dio/dio.dart';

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
      final body = resp.data?.trim();
      if (body == null || body.isEmpty) return null;
      final firstHttp = body.indexOf('http');
      if (firstHttp < 0) return null;
      // Trim trailing whitespace / extra chars — the server sometimes returns
      // `url\n` or CSS-wrapped text.
      final urlEnd = body.indexOf(RegExp(r'[\s"<]'), firstHttp);
      final url = urlEnd < 0
          ? body.substring(firstHttp)
          : body.substring(firstHttp, urlEnd);
      return url.isEmpty ? null : url;
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return null;
    } catch (_) {
      return null;
    }
  }
}
