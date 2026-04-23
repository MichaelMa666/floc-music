import 'package:dio/dio.dart';

/// 酷我 (kw) search-suggestion endpoint.
///
/// Mirrors lx-music `src/utils/musicSdk/kw/tipSearch.js`.
class KwTipSearch {
  static const _endpoint = 'https://tips.kuwo.cn/t.s';

  final Dio _dio;
  const KwTipSearch(this._dio);

  Future<List<String>> tipSearch(
    String keyword, {
    CancelToken? cancel,
  }) async {
    try {
      final resp = await _dio.getUri<Map<String, dynamic>>(
        Uri.parse(_endpoint).replace(
          queryParameters: {
            'corp': 'kuwo',
            'newver': '3',
            'p2p': '1',
            'notrace': '0',
            'c': 'mbox',
            'w': keyword,
            'encoding': 'utf8',
            'rformat': 'json',
          },
        ),
        options: Options(
          headers: const {'Referer': 'http://www.kuwo.cn/'},
        ),
        cancelToken: cancel,
      );
      final body = resp.data;
      if (body == null) return const [];
      final items = body['WORDITEMS'];
      if (items is! List) return const [];
      return [
        for (final it in items)
          if (it is Map && it['RELWORD'] != null) it['RELWORD'].toString(),
      ];
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return const [];
    } catch (_) {
      return const [];
    }
  }
}
