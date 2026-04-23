import 'package:dio/dio.dart';

import '../../types.dart';
import '../source.dart';
import 'lyric.dart';
import 'music_search.dart';
import 'pic.dart';
import 'tip_search.dart';

/// 酷我音乐 (kw) source.
///
/// Mirrors lx-music `src/utils/musicSdk/kw/index.js`.
class KwSource implements Source {
  final KwMusicSearch _search;
  final KwTipSearch _tipSearch;
  final KwLyric _lyric;
  final KwPic _pic;

  KwSource(Dio dio)
      : _search = KwMusicSearch(dio),
        _tipSearch = KwTipSearch(dio),
        _lyric = KwLyric(dio),
        _pic = KwPic(dio);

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
  Future<LyricInfo> getLyric(MusicInfo info, {CancelToken? cancel}) =>
      _lyric.getLyric(info, cancel: cancel);

  @override
  Future<String?> getPicUrl(MusicInfo info, {CancelToken? cancel}) async {
    final existing = info.meta.picUrl;
    if (existing != null && existing.isNotEmpty) return existing;
    return _pic.getPic(info, cancel: cancel);
  }
}
