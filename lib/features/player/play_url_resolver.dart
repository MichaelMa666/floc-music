import 'package:dio/dio.dart';

import '../../music_sdk/api_source.dart';
import '../../music_sdk/music_sdk.dart';
import '../../music_sdk/types.dart';

/// The result of resolving a playable URL. When resolution falls through to
/// another source (via findMusic), [info] reflects that alternative — callers
/// use it to display "现在播放的是：`alt.source.displayName`" in the UI.
class ResolvedUrl {
  final MusicInfo info;
  final MusicUrlInfo url;

  const ResolvedUrl({required this.info, required this.url});
}

/// Resolves a playable URL. Implementations chain together:
///   ProxyResolver   -> calls [MusicUrlProvider], falls back to findMusic
///   LocalFirstResolver (M7) -> checks downloads table, delegates otherwise
abstract class PlayUrlResolver {
  Future<ResolvedUrl> resolve(
    MusicInfo song,
    Quality quality, {
    CancelToken? cancel,
  });
}

/// Default [PlayUrlResolver]: ask the configured [MusicUrlProvider]; on
/// failure walk findMusic candidates and return the first that resolves.
///
/// Mirrors lx-music `src/core/music/utils.ts:getOtherSource`.
class ProxyPlayUrlResolver implements PlayUrlResolver {
  final MusicSdk sdk;
  final MusicUrlProvider urlProvider;

  const ProxyPlayUrlResolver({required this.sdk, required this.urlProvider});

  @override
  Future<ResolvedUrl> resolve(
    MusicInfo song,
    Quality quality, {
    CancelToken? cancel,
  }) async {
    try {
      final url = await urlProvider.getUrl(song, quality, cancel: cancel);
      return ResolvedUrl(info: song, url: url);
    } on MusicUrlException catch (primary) {
      final alternatives = await _safeFindMusic(song, cancel);
      for (final alt in alternatives) {
        try {
          final url = await urlProvider.getUrl(alt, quality, cancel: cancel);
          return ResolvedUrl(info: alt, url: url);
        } on MusicUrlException {
          continue;
        }
      }
      throw UrlNotFoundException(
        'all sources exhausted (primary: ${primary.runtimeType})',
      );
    }
  }

  Future<List<MusicInfo>> _safeFindMusic(MusicInfo song, CancelToken? cancel) async {
    try {
      return await sdk.findMusic(song, cancel: cancel);
    } catch (_) {
      return const [];
    }
  }
}
