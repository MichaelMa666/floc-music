import 'package:dio/dio.dart';

import '../../types.dart';
import '../source.dart';
import 'lyric.dart';
import 'music_search.dart';
import 'tip_search.dart';

/// 网易云音乐 (wy) source.
///
/// Mirrors lx-music `src/utils/musicSdk/wy/index.js`.
class WySource implements Source {
  final WyMusicSearch _search;
  final WyTipSearch _tipSearch;
  final WyLyric _lyric;

  WySource(Dio dio)
      : _search = WyMusicSearch(dio),
        _tipSearch = WyTipSearch(dio),
        _lyric = WyLyric(dio);

  @override
  MusicSource get id => MusicSource.wy;

  @override
  String get displayName => MusicSource.wy.displayName;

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
  Future<LyricInfo> getLyric(MusicInfo info, {CancelToken? cancel}) =>
      _lyric.getLyric(info, cancel: cancel);

  @override
  Future<String?> getPicUrl(MusicInfo info, {CancelToken? cancel}) async =>
      info.meta.picUrl;
}
