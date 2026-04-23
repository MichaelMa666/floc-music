import 'package:dio/dio.dart';

import '../../internal/format.dart';
import 'crypto.dart';

/// 网易云 (wy) search-suggestion endpoint (weapi-signed POST).
///
/// Mirrors lx-music `src/utils/musicSdk/wy/tipSearch.js`.
///
/// Response shape: `{code, result: {songs: [{name, artists: [{name}]}]}}`.
/// We format each tip as `"<name> - <artist1、artist2>"`.
class WyTipSearch {
  static const _endpoint = 'https://music.163.com/weapi/search/suggest/web';

  final Dio _dio;
  const WyTipSearch(this._dio);

  Future<List<String>> tipSearch(
    String keyword, {
    CancelToken? cancel,
  }) async {
    try {
      final form = weapiForm({'s': keyword});
      final resp = await _dio.postUri<Map<String, dynamic>>(
        Uri.parse(_endpoint),
        data: form,
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          headers: const {
            'referer': 'https://music.163.com/',
            'origin': 'https://music.163.com/',
            'User-Agent':
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36',
          },
        ),
        cancelToken: cancel,
      );
      final body = resp.data;
      if (body == null) return const [];
      if ((body['code'] as num?)?.toInt() != 200) return const [];
      final result = body['result'];
      if (result is! Map) return const [];
      final songs = result['songs'];
      if (songs is! List) return const [];
      return [
        for (final s in songs)
          if (s is Map)
            '${s['name'] ?? ''} - ${formatSingerName(s['artists'])}',
      ];
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return const [];
    } catch (_) {
      return const [];
    }
  }
}
