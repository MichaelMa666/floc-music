import 'package:dio/dio.dart';

import '../../internal/format.dart';
import '../../types.dart';

/// 酷我 (kw) song-search endpoint.
///
/// Mirrors lx-music `src/utils/musicSdk/kw/musicSearch.js`.
class KwMusicSearch {
  static const _endpoint = 'http://search.kuwo.cn/r.s';
  static const _maxRetries = 3;

  /// N_MINFO sample: `level:B,bitrate:128,format:mp3,size:3.22M;level:A,...`
  static final _mInfoRe = RegExp(
    r'level:(\w+),bitrate:(\d+),format:(\w+),size:([\w.]+)',
  );

  final Dio _dio;
  const KwMusicSearch(this._dio);

  Future<SearchResult> search(
    String keyword, {
    int page = 1,
    int limit = 30,
    CancelToken? cancel,
  }) async {
    Object? lastError;
    for (var attempt = 0; attempt < _maxRetries; attempt++) {
      try {
        final resp = await _dio.getUri<Map<String, dynamic>>(
          Uri.parse(_endpoint).replace(
            queryParameters: {
              'client': 'kt',
              'all': keyword,
              'pn': '${page - 1}',
              'rn': '$limit',
              'uid': '794762570',
              'ver': 'kwplayer_ar_9.2.2.1',
              'vipver': '1',
              'show_copyright_off': '1',
              'newver': '1',
              'ft': 'music',
              'cluster': '0',
              'strategy': '2012',
              'encoding': 'utf8',
              'rformat': 'json',
              'vermerge': '1',
              'mobi': '1',
              'issubtitle': '1',
            },
          ),
          cancelToken: cancel,
        );
        final body = resp.data;
        if (body == null) {
          lastError = 'empty body';
          continue;
        }
        // kw returns strings for these numeric-ish fields.
        final show = body['SHOW']?.toString();
        final totalRaw = body['TOTAL']?.toString() ?? '0';
        if (totalRaw != '0' && show == '0') {
          lastError = 'SHOW=0 (kw rate-limit / temporary failure)';
          continue;
        }
        final rawList = body['abslist'];
        if (rawList is! List) {
          lastError = 'missing abslist';
          continue;
        }
        final list = _handleResult(rawList);
        final total = int.tryParse(totalRaw) ?? list.length;
        final allPage = limit > 0 ? (total / limit).ceil() : 1;
        return SearchResult(
          source: MusicSource.kw,
          list: list,
          page: page,
          limit: limit,
          total: total,
          allPage: allPage,
        );
      } on DioException catch (e) {
        if (CancelToken.isCancel(e)) rethrow;
        lastError = e;
      } catch (e) {
        lastError = e;
      }
    }
    throw NetworkSearchException(
      MusicSource.kw,
      'kw search failed after $_maxRetries attempts: $lastError',
      cause: lastError is Object ? lastError : null,
    );
  }

  List<MusicInfo> _handleResult(List<dynamic> raw) {
    final result = <MusicInfo>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final parsed = _parseItem(item);
      if (parsed != null) result.add(parsed);
    }
    return result;
  }

  MusicInfo? _parseItem(Map item) {
    final musicRid = item['MUSICRID']?.toString();
    if (musicRid == null || musicRid.isEmpty) return null;
    final songId = musicRid.startsWith('MUSIC_')
        ? musicRid.substring('MUSIC_'.length)
        : musicRid;

    final nMinfo = item['N_MINFO']?.toString();
    if (nMinfo == null) return null;

    // Parse semicolon-separated quality descriptors in ascending bitrate order,
    // then reverse (like lx does) so the UI shows highest quality first.
    final qualities = <MusicQuality>[];
    for (final chunk in nMinfo.split(';')) {
      final m = _mInfoRe.firstMatch(chunk);
      if (m == null) continue;
      final bitrate = m.group(2);
      final size = m.group(4)?.toUpperCase();
      final q = _mapBitrate(bitrate);
      if (q == null) continue;
      qualities.add(MusicQuality(quality: q, formattedSize: size));
    }
    final reversed = qualities.reversed.toList();

    final interval = durationFromSeconds(item['DURATION']);
    final albumId = decodeName(item['ALBUMID']?.toString() ?? '');
    final albumName = item['ALBUM']?.toString().isNotEmpty == true
        ? decodeName(item['ALBUM'].toString())
        : '';

    return MusicInfo(
      id: MusicInfo.buildId(MusicSource.kw, songId),
      name: decodeName(item['SONGNAME']?.toString()),
      // lx's `formatSinger` replaces `&` with `、`; formatSingerName on a
      // pre-joined singer string already decodes entities, so apply the
      // separator swap on top.
      singer: decodeName(item['ARTIST']?.toString()).replaceAll('&', '、'),
      source: MusicSource.kw,
      interval: interval,
      meta: MusicInfoMetaOnline(
        songId: songId,
        albumName: albumName,
        albumId: albumId.isEmpty ? null : albumId,
        picUrl: null,
        qualities: reversed,
      ),
    );
  }

  Quality? _mapBitrate(String? bitrate) => switch (bitrate) {
    '4000' => Quality.flac24bit,
    '2000' => Quality.flac,
    '320' => Quality.q320k,
    '128' => Quality.q128k,
    _ => null,
  };
}
