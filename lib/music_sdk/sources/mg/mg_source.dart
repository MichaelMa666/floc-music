import 'package:dio/dio.dart';

import '../../types.dart';
import '../source.dart';
import 'music_search.dart';
import 'tip_search.dart';

/// 咪咕音乐 (mg) source.
///
/// Mirrors lx-music `src/utils/musicSdk/mg/index.js`.
///
/// Lyric involves TEA decryption of MRC files (lx's `utils/mrc.js`) and is
/// deferred to milestone M5 per docs/plan.md.
class MgSource implements Source {
  final MgMusicSearch _search;
  final MgTipSearch _tipSearch;

  MgSource(Dio dio)
      : _search = MgMusicSearch(dio),
        _tipSearch = MgTipSearch(dio);

  @override
  MusicSource get id => MusicSource.mg;

  @override
  String get displayName => MusicSource.mg.displayName;

  @override
  List<Quality> get supportedQualities =>
      const [Quality.q128k, Quality.q320k, Quality.flac, Quality.flac24bit];

  @override
  Future<SearchResult> search(
    String keyword, {
    int page = 1,
    int limit = 20,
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
