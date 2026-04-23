import 'package:dio/dio.dart';

/// 咪咕 (mg) search-suggestion endpoint.
///
/// Mirrors lx-music `src/utils/musicSdk/mg/tipSearch.js`. Returns
/// `"<name> - <singerName>"` strings per lx's formatting.
class MgTipSearch {
  static const _endpoint = 'https://music.migu.cn/v3/api/search/suggest';

  final Dio _dio;
  const MgTipSearch(this._dio);

  Future<List<String>> tipSearch(
    String keyword, {
    CancelToken? cancel,
  }) async {
    try {
      final resp = await _dio.getUri<Map<String, dynamic>>(
        Uri.parse(_endpoint).replace(
          queryParameters: {'keyword': keyword},
        ),
        options: Options(
          headers: const {'referer': 'https://music.migu.cn/v3'},
        ),
        cancelToken: cancel,
      );
      final body = resp.data;
      if (body == null) return const [];
      // Body may be wrapped in {data: {songs: [...]}} or plain {songs: [...]}
      final dataMap = body['data'] is Map ? body['data'] as Map : body;
      final songs = dataMap['songs'];
      if (songs is! List) return const [];
      return [
        for (final s in songs)
          if (s is Map) '${s['name'] ?? ''} - ${s['singerName'] ?? ''}',
      ];
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return const [];
    } catch (_) {
      return const [];
    }
  }
}
