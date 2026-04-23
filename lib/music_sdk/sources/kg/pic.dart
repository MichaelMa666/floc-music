import 'package:dio/dio.dart';

import '../../types.dart';

/// KG cover-art fetcher. POSTs a resource descriptor and unwraps the image URL
/// (substituting `{size}` with the first size the response declares).
///
/// Mirrors lx-music `src/utils/musicSdk/kg/pic.js`.
class KgPic {
  static const _endpoint = 'http://media.store.kugou.com/v1/get_res_privilege';
  static const _headers = {
    'KG-RC': '1',
    'KG-THash': 'expand_search_manager.cpp:852736169:451',
    'User-Agent': 'KuGou2012-9020-ExpandSearchManager',
  };

  final Dio _dio;
  const KgPic(this._dio);

  Future<String?> getPic(
    MusicInfo info, {
    CancelToken? cancel,
  }) async {
    if (info.meta is! MusicInfoMetaKg) return null;
    final meta = info.meta as MusicInfoMetaKg;

    // kg occasionally returns a 32-char audioId that isn't the real album_audio_id;
    // in that case fall back to splitting out the leading id segment.
    // Mirrors lx kg/pic.js:24-26 (`songInfo.songmid.length == 32 ? audioId.split('_')[0] : songmid`).
    final songId = meta.songId;
    final albumAudioId = songId.length == 32 ? songId.split('_')[0] : songId;

    try {
      final resp = await _dio.postUri<Map<String, dynamic>>(
        Uri.parse(_endpoint),
        options: Options(headers: _headers),
        data: {
          'appid': 1001,
          'area_code': '1',
          'behavior': 'play',
          'clientver': '9020',
          'need_hash_offset': 1,
          'relate': 1,
          'resource': [
            {
              'album_audio_id': albumAudioId,
              'album_id': meta.albumId,
              'hash': meta.hash,
              'id': 0,
              'name': '${info.singer} - ${info.name}.mp3',
              'type': 'audio',
            },
          ],
          'token': '',
          'userid': 2626431536,
          'vip': 1,
        },
        cancelToken: cancel,
      );
      final body = resp.data;
      if (body == null) return null;
      if (body['error_code'] != 0) return null;
      final data = body['data'];
      if (data is! List || data.isEmpty) return null;
      final first = data[0];
      if (first is! Map) return null;
      final picInfo = first['info'];
      if (picInfo is! Map) return null;
      final template = picInfo['image']?.toString();
      if (template == null || template.isEmpty) return null;

      final sizes = picInfo['imgsize'];
      if (sizes is List && sizes.isNotEmpty) {
        return template.replaceAll('{size}', sizes[0].toString());
      }
      return template;
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      return null;
    } catch (_) {
      return null;
    }
  }
}
