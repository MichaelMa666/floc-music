import 'package:dio/dio.dart';

/// QQ 音乐 (tx) search-suggestion endpoint.
///
/// Mirrors lx-music `src/utils/musicSdk/tx/tipSearch.js`.
class TxTipSearch {
  static const _endpoint = 'https://c.y.qq.com/splcloud/fcgi-bin/smartbox_new.fcg';

  final Dio _dio;
  const TxTipSearch(this._dio);

  Future<List<String>> tipSearch(
    String keyword, {
    CancelToken? cancel,
  }) async {
    try {
      final resp = await _dio.getUri<Map<String, dynamic>>(
        Uri.parse(_endpoint).replace(
          queryParameters: {
            'is_xml': '0',
            'format': 'json',
            'key': keyword,
            'loginUin': '0',
            'hostUin': '0',
            'inCharset': 'utf8',
            'outCharset': 'utf-8',
            'notice': '0',
            'platform': 'yqq',
            'needNewCode': '0',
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
      if (body == null) return const [];
      if ((body['code'] as num?)?.toInt() != 0) return const [];
      final data = body['data'];
      if (data is! Map) return const [];
      final song = data['song'];
      if (song is! Map) return const [];
      final itemList = song['itemlist'];
      if (itemList is! List) return const [];
      return [
        for (final it in itemList)
          if (it is Map) '${it['name'] ?? ''} - ${it['singer'] ?? ''}',
      ];
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return const [];
    } catch (_) {
      return const [];
    }
  }
}
