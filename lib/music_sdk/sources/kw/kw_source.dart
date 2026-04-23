import 'package:dio/dio.dart';

import '../../types.dart';
import '../source.dart';
import 'music_search.dart';
import 'tip_search.dart';

/// 酷我音乐 (kw) source.
///
/// Mirrors lx-music `src/utils/musicSdk/kw/index.js`.
///
/// Lyric + pic aren't implemented yet — those live in milestone M5 per
/// docs/plan.md. kw lyric needs GB18030 decoding or a JSON-endpoint rewrite;
/// stubbed for now.
class KwSource implements Source {
  final KwMusicSearch _search;
  final KwTipSearch _tipSearch;

  KwSource(Dio dio)
      : _search = KwMusicSearch(dio),
        _tipSearch = KwTipSearch(dio);

  @override
  MusicSource get id => MusicSource.kw;

  @override
  String get displayName => MusicSource.kw.displayName;

  @override
  List<Quality> get supportedQualities =>
      const [Quality.q128k, Quality.q320k, Quality.flac, Quality.flac24bit];

  @override
  Future<SearchResult> search(
    String keyword, {
    int page = 1,
    int limit = 30,
    CancelToken? cancel,
  }) => _search.search(keyword, page: page, limit: limit, cancel: cancel);

  @override
  Future<List<String>> tipSearch(String keyword, {CancelToken? cancel}) =>
      _tipSearch.tipSearch(keyword, cancel: cancel);

  @override
  Future<LyricInfo> getLyric(MusicInfo info, {CancelToken? cancel}) async =>
      LyricInfo.empty;

  @override
  Future<String?> getPicUrl(MusicInfo info, {CancelToken? cancel}) async =>
      info.meta.picUrl;
}
