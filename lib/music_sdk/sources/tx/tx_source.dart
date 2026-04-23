import 'package:dio/dio.dart';

import '../../types.dart';
import '../source.dart';
import 'lyric.dart';
import 'music_search.dart';
import 'tip_search.dart';

/// QQ 音乐 (tx) source.
///
/// Mirrors lx-music `src/utils/musicSdk/tx/index.js`.
class TxSource implements Source {
  final TxMusicSearch _search;
  final TxTipSearch _tipSearch;
  final TxLyric _lyric;

  TxSource(Dio dio)
      : _search = TxMusicSearch(dio),
        _tipSearch = TxTipSearch(dio),
        _lyric = TxLyric(dio);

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
  Future<LyricInfo> getLyric(MusicInfo info, {CancelToken? cancel}) =>
      _lyric.getLyric(info, cancel: cancel);

  @override
  Future<String?> getPicUrl(MusicInfo info, {CancelToken? cancel}) async =>
      info.meta.picUrl;
}
