import 'package:dio/dio.dart';

import '../../types.dart';
import '../source.dart';
import 'lyric.dart';
import 'music_search.dart';
import 'pic.dart';
import 'tip_search.dart';

/// 酷狗音乐 (kg) source.
///
/// Composition: one module per endpoint (search / tipSearch / lyric / pic),
/// each accepting a shared [Dio] so HTTP config (retries, UA) lives in one
/// place. Mirrors lx-music `src/utils/musicSdk/kg/index.js`.
class KgSource implements Source {
  final KgMusicSearch _search;
  final KgTipSearch _tipSearch;
  final KgLyric _lyric;
  final KgPic _pic;

  KgSource(Dio dio)
      : _search = KgMusicSearch(dio),
        _tipSearch = KgTipSearch(dio),
        _lyric = KgLyric(dio),
        _pic = KgPic(dio);

  @override
  MusicSource get id => MusicSource.kg;

  @override
  String get displayName => MusicSource.kg.displayName;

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
