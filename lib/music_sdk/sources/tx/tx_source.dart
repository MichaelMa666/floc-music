import 'package:dio/dio.dart';

import '../../types.dart';
import '../source.dart';
import 'music_search.dart';
import 'tip_search.dart';

/// QQ 音乐 (tx) source.
///
/// Mirrors lx-music `src/utils/musicSdk/tx/index.js`.
///
/// Lyric ported separately in M5 — it needs base64-decoded LRC + optional
/// translation (see lx `tx/lyric.js`).
class TxSource implements Source {
  final TxMusicSearch _search;
  final TxTipSearch _tipSearch;

  TxSource(Dio dio)
      : _search = TxMusicSearch(dio),
        _tipSearch = TxTipSearch(dio);

  @override
  MusicSource get id => MusicSource.tx;

  @override
  String get displayName => MusicSource.tx.displayName;

  @override
  List<Quality> get supportedQualities =>
      const [Quality.q128k, Quality.q320k, Quality.flac, Quality.flac24bit];

  @override
  Future<SearchResult> search(
    String keyword, {
    int page = 1,
    int limit = 50,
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
