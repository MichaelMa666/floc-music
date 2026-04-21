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
class LxmusicApiProvider implements MusicUrlProvider {
  final Dio dio;
  final String baseUrl;
  final String requestKey;

  const LxmusicApiProvider({
    required this.dio,
    this.baseUrl = kDefaultMusicUrlApiBase,
    this.requestKey = kDefaultMusicUrlApiKey,
  });

  @override
  Future<MusicUrlInfo> getUrl(
    MusicInfo info,
    Quality quality, {
    CancelToken? cancel,
  }) async {
    // TODO(agent-a): implement per contract.md §7.2.
    // - Resolve songId: kg uses meta.hash; others use meta.songId.
    // - GET {baseUrl}/url/{source.code}/{songId}/{quality.code}
    //   with header X-Request-Key: {requestKey}
    // - Map body.code:
    //     0 -> MusicUrlInfo
    //     1 -> BlockedUrlException
    //     2 -> UrlNotFoundException
    //     5 -> RateLimitedUrlException
    //     other -> NetworkUrlException
    throw UnimplementedError(
      'LxmusicApiProvider.getUrl: implement per contract.md §7.2',
    );
  }
}
