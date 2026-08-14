import 'package:dio/dio.dart';

import '../core/constants.dart';
import 'matching/normalize.dart';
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

/// Resolves any source's song through Kuwo by title + artist.
///
/// This endpoint is one of the fallbacks used by the QDY aggregate LX source.
/// Unlike the old Huibq proxy it does not need the original platform's song
/// id, so songs found on kg/tx/wy/mg can still play when Kuwo has a matching
/// recording.
class KuwoSearchUrlProvider implements MusicUrlProvider {
  final Dio dio;
  final String endpoint;

  const KuwoSearchUrlProvider({
    required this.dio,
    this.endpoint = kKuwoResolverApi,
  });

  @override
  Future<MusicUrlInfo> getUrl(
    MusicInfo info,
    Quality quality, {
    CancelToken? cancel,
  }) async {
    final br = switch (quality) {
      Quality.q128k => 7,
      Quality.q320k => 5,
      _ => throw UnsupportedQualityException(quality),
    };

    try {
      final response = await dio.get<dynamic>(
        endpoint,
        queryParameters: {
          'msg': '${info.name}${info.singer}',
          'n': 1,
          'br': br,
        },
        options: Options(headers: const {'Accept': 'application/json'}),
        cancelToken: cancel,
      );
      final body = response.data;
      final data = body is Map ? body['data'] : null;
      if (data is! Map) {
        throw const UrlNotFoundException('Kuwo resolver returned no song');
      }

      final resolvedName = data['song']?.toString() ?? '';
      final resolvedSinger = data['singer']?.toString() ?? '';
      if (!_matches(info.name, resolvedName) ||
          !_matchesSinger(info.singer, resolvedSinger)) {
        throw const UrlNotFoundException('Kuwo resolver result mismatch');
      }

      final url = data['url']?.toString();
      if (url == null || !url.startsWith(RegExp(r'https?://'))) {
        throw const UrlNotFoundException('Kuwo resolver returned no URL');
      }
      return MusicUrlInfo(id: info.id, url: url, quality: quality);
    } on MusicUrlException {
      rethrow;
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) rethrow;
      throw NetworkUrlException(
        error.message ?? error.toString(),
        cause: error,
      );
    } catch (error) {
      throw NetworkUrlException(error.toString(), cause: error);
    }
  }

  bool _matches(String expected, String actual) {
    final a = filterStr(expected);
    final b = filterStr(actual);
    return a.isNotEmpty && b.isNotEmpty && (a.contains(b) || b.contains(a));
  }

  bool _matchesSinger(String expected, String actual) {
    final a = filterStr(sortSingers(expected));
    final b = filterStr(sortSingers(actual));
    return a.isEmpty || b.isEmpty || a.contains(b) || b.contains(a);
  }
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
    final url = '$trimmedBase/url/${info.source.code}/$songId/${quality.code}';

    try {
      final resp = await dio.getUri<Map<String, dynamic>>(
        Uri.parse(url),
        options: Options(
          headers: {'X-Request-Key': requestKey, 'User-Agent': kAppUserAgent},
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
