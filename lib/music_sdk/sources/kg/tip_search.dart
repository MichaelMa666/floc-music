import 'package:dio/dio.dart';

/// KG search-suggestion endpoint.
///
/// Mirrors lx-music `src/utils/musicSdk/kg/tipSearch.js` (currently commented
/// out in lx's index.js, but the endpoint still works).
class KgTipSearch {
  static const _endpoint = 'https://searchtip.kugou.com/getSearchTip';

  final Dio _dio;
  const KgTipSearch(this._dio);

  Future<List<String>> tipSearch(
    String keyword, {
    CancelToken? cancel,
  }) async {
    try {
      final resp = await _dio.getUri<dynamic>(
        Uri.parse(_endpoint).replace(
          queryParameters: {
            'MusicTipCount': '10',
            'keyword': keyword,
          },
        ),
        options: Options(
          headers: const {'referer': 'https://www.kugou.com/'},
        ),
        cancelToken: cancel,
      );
      final data = resp.data;
      if (data is! List || data.isEmpty) return const [];
      final first = data[0];
      if (first is! Map) return const [];
      final records = first['RecordDatas'];
      if (records is! List) return const [];
      return [
        for (final r in records)
          if (r is Map && r['HintInfo'] != null) r['HintInfo'].toString(),
      ];
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return const [];
    } catch (_) {
      return const [];
    }
  }
}
