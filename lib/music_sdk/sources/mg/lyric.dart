import 'package:dio/dio.dart';

import '../../types.dart';

/// 咪咕 (mg) lyric endpoint.
///
/// Prefers [MusicInfoMetaMg.lrcUrl] (plain UTF-8 LRC) because it avoids the
/// XXTEA-decrypt path lx uses for `.mrc` files. The M5 scope is per-line
/// highlighting, so plain LRC is sufficient; per-word (`yrc`) support from
/// decrypted MRC can land in a future pass.
///
/// Translation comes from `trcUrl` when present.
///
/// Mirrors lx-music `src/utils/musicSdk/mg/lyric.js` minus `utils/mrc.js`.
class MgLyric {
  final Dio _dio;
  const MgLyric(this._dio);

  Future<LyricInfo> getLyric(MusicInfo info, {CancelToken? cancel}) async {
    if (info.meta is! MusicInfoMetaMg) return LyricInfo.empty;
    final meta = info.meta as MusicInfoMetaMg;
    final lrcUrl = meta.lrcUrl;
    if (lrcUrl == null || lrcUrl.isEmpty) return LyricInfo.empty;

    try {
      final lrc = await _fetchText(lrcUrl, cancel);
      if (lrc == null || lrc.trim().isEmpty) return LyricInfo.empty;
      final trcUrl = meta.trcUrl;
      String? trans;
      if (trcUrl != null && trcUrl.isNotEmpty) {
        trans = await _fetchText(trcUrl, cancel);
      }
      return LyricInfo(
        lyric: lrc,
        tlyric: trans == null || trans.trim().isEmpty ? null : trans,
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return LyricInfo.empty;
    } catch (_) {
      return LyricInfo.empty;
    }
  }

  Future<String?> _fetchText(String url, CancelToken? cancel) async {
    try {
      final resp = await _dio.getUri<String>(
        Uri.parse(url),
        options: Options(
          responseType: ResponseType.plain,
          headers: const {
            'Referer': 'https://app.c.nf.migu.cn/',
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 5.1.1; Nexus 6 Build/LYZ28E) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/59.0.3071.115 Mobile Safari/537.36',
            'channel': '0146921',
          },
        ),
        cancelToken: cancel,
      );
      return resp.data;
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return null;
    }
  }
}
