import 'package:dio/dio.dart';

import '../core/constants.dart';
import 'types.dart';

/// Resolves the playable URL for a [MusicInfo].
///
/// Kept separate from [Source] because we always go through a remote proxy
/// (lxmusicapi-style) rather than per-source crypto. Swappable via settings.
abstract class MusicUrlProvider {
  Future<MusicUrlInfo> getUrl(
    MusicInfo info,
    Quality quality, {
    CancelToken? cancel,
  });
}

/// Default provider: the lxmusicapi-compatible proxy.
///
/// Wire-compatible with the user script at
/// https://raw.githubusercontent.com/pdone/lx-music-source/main/huibq/latest.js
/// (see docs/contract.md §7.2).
///
/// Endpoint: `GET {baseUrl}/url/{source}/{songId}/{quality}`, header
/// `X-Request-Key: {requestKey}`. Body `{code, url, msg}` where code 0 = ok.
class LxmusicApiProvider implements MusicUrlProvider {
  final Dio dio;
  final String baseUrl;
  final String requestKey;

  /// Qualities the proxy is known to support. Anything outside this set
  /// short-circuits to [UnsupportedQualityException] without a round-trip.
  static const Set<Quality> defaultSupported = {Quality.q128k, Quality.q320k};
  final Set<Quality> supportedQualities;

  LxmusicApiProvider({
    required this.dio,
    this.baseUrl = kDefaultMusicUrlApiBase,
    this.requestKey = kDefaultMusicUrlApiKey,
    Set<Quality>? supportedQualities,
  }) : supportedQualities = supportedQualities ?? defaultSupported;

  @override
  Future<MusicUrlInfo> getUrl(
    MusicInfo info,
    Quality quality, {
    CancelToken? cancel,
  }) async {
    if (!supportedQualities.contains(quality)) {
      throw UnsupportedQualityException(quality);
    }
    final songId = _resolveSongId(info);
    final trimmedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final url =
        '$trimmedBase/url/${info.source.code}/$songId/${quality.code}';

    try {
      final resp = await dio.getUri<Map<String, dynamic>>(
        Uri.parse(url),
        options: Options(
          headers: {
            'X-Request-Key': requestKey,
            'User-Agent': kAppUserAgent,
          },
        ),
        cancelToken: cancel,
      );
      final body = resp.data;
      if (body == null) {
        throw const NetworkUrlException('empty body');
      }
      final code = int.tryParse('${body['code']}');
      switch (code) {
        case 0:
          final streamUrl = body['url']?.toString();
          if (streamUrl == null || streamUrl.isEmpty) {
            throw const UrlNotFoundException('code=0 but url missing');
          }
          return MusicUrlInfo(id: info.id, url: streamUrl, quality: quality);
        case 1:
          throw const BlockedUrlException();
        case 2:
          throw const UrlNotFoundException();
        case 5:
          throw const RateLimitedUrlException();
        default:
          throw NetworkUrlException(
            'proxy code=$code msg=${body['msg'] ?? ''}',
          );
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      throw NetworkUrlException(e.message ?? e.toString(), cause: e);
    }
  }

  /// kg pulls the song URL by hash (see `huibq/latest.js`), everything else
  /// uses the per-source songId on `meta`.
  String _resolveSongId(MusicInfo info) => switch (info.meta) {
    MusicInfoMetaKg(:final hash) => hash,
    MusicInfoMeta m => m.songId,
  };
}
