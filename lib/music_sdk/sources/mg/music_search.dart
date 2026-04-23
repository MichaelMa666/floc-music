import 'package:dio/dio.dart';

import '../../internal/format.dart';
import '../../types.dart';
import 'crypto.dart';

/// 咪咕 (mg) song-search endpoint.
///
/// Mirrors lx-music `src/utils/musicSdk/mg/musicSearch.js`.
class MgMusicSearch {
  static const _endpoint = 'https://jadeite.migu.cn/music_search/v3/search/searchAll';
  static const _maxRetries = 3;

  final Dio _dio;
  const MgMusicSearch(this._dio);

  Future<SearchResult> search(
    String keyword, {
    int page = 1,
    int limit = 20,
    CancelToken? cancel,
  }) async {
    Object? lastError;
    for (var attempt = 0; attempt < _maxRetries; attempt++) {
      try {
        final sig = MgSignature.forSearch(keyword);
        final resp = await _dio.getUri<Map<String, dynamic>>(
          Uri.parse(_endpoint).replace(
            queryParameters: {
              'isCorrect': '0',
              'isCopyright': '1',
              'searchSwitch':
                  '{"song":1,"album":0,"singer":0,"tagSong":1,"mvSong":0,"bestShow":1,"songlist":0,"lyricSong":0}',
              'pageSize': '$limit',
              'text': keyword,
              'pageNo': '$page',
              'sort': '0',
              'sid': 'USS',
            },
          ),
          options: Options(
            headers: {
              'uiVersion': 'A_music_3.6.1',
              'deviceId': sig.deviceId,
              'timestamp': sig.timestamp,
              'sign': sig.sign,
              'channel': '0146921',
              'User-Agent':
                  'Mozilla/5.0 (Linux; U; Android 11.0.0; zh-cn; MI 11 Build/OPR1.170623.032) AppleWebKit/534.30 (KHTML, like Gecko) Version/4.0 Mobile Safari/534.30',
            },
          ),
          cancelToken: cancel,
        );
        final body = resp.data;
        if (body == null) {
          lastError = 'empty body';
          continue;
        }
        final code = body['code']?.toString();
        if (code != '000000') {
          lastError = 'code=$code info=${body['info']}';
          continue;
        }
        final songResult = body['songResultData'];
        if (songResult is! Map) {
          lastError = 'missing songResultData';
          continue;
        }
        final rawList = songResult['resultList'];
        final list = rawList is List ? _filterData(rawList) : <MusicInfo>[];
        final total = int.tryParse('${songResult['totalCount'] ?? 0}') ?? list.length;
        final allPage = limit > 0 ? (total / limit).ceil() : 1;
        return SearchResult(
          source: MusicSource.mg,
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
      MusicSource.mg,
      'mg search failed after $_maxRetries attempts: $lastError',
      cause: lastError is Object ? lastError : null,
    );
  }

  /// mg's resultList is a **list of lists** (search buckets). Flatten while
  /// deduping by `copyrightId`. Mirrors `filterData` in lx.
  List<MusicInfo> _filterData(List<dynamic> raw) {
    final seen = <String>{};
    final out = <MusicInfo>[];
    for (final bucket in raw) {
      if (bucket is! List) continue;
      for (final data in bucket) {
        if (data is! Map) continue;
        final songId = data['songId']?.toString();
        final copyrightId = data['copyrightId']?.toString();
        if (songId == null || songId.isEmpty) continue;
        if (copyrightId == null || copyrightId.isEmpty) continue;
        if (!seen.add(copyrightId)) continue;

        final qualities = <MusicQuality>[];
        final audioFormats = data['audioFormats'];
        if (audioFormats is List) {
          for (final f in audioFormats) {
            if (f is! Map) continue;
            final q = _mapFormat(f['formatType']?.toString());
            if (q == null) continue;
            // mg sometimes returns asize/isize as "12345" (string) instead of
            // a number. Coerce so the cast doesn't blow the whole response.
            final size = _asNum(f['asize']) ?? _asNum(f['isize']);
            qualities.add(
              MusicQuality(
                quality: q,
                formattedSize: size == null ? null : sizeFormate(size),
              ),
            );
          }
        }

        var img = data['img3']?.toString();
        if (img == null || img.isEmpty) img = data['img2']?.toString();
        if (img == null || img.isEmpty) img = data['img1']?.toString();
        if (img != null && img.isNotEmpty && !RegExp(r'^https?:').hasMatch(img)) {
          img = 'http://d.musicapp.migu.cn$img';
        }

        out.add(
          MusicInfo(
            id: MusicInfo.buildId(MusicSource.mg, songId),
            name: decodeName(data['name']?.toString()),
            singer: formatSingerName(data['singerList']),
            source: MusicSource.mg,
            interval: durationFromSeconds(data['duration']),
            meta: MusicInfoMetaMg(
              songId: songId,
              albumName: decodeName(data['album']?.toString() ?? ''),
              albumId: data['albumId']?.toString(),
              picUrl: img == null || img.isEmpty ? null : img,
              qualities: qualities,
              copyrightId: copyrightId,
              lrcUrl: data['lrcUrl']?.toString(),
              mrcUrl: data['mrcurl']?.toString(),
              trcUrl: data['trcUrl']?.toString(),
            ),
          ),
        );
      }
    }
    return out;
  }

  Quality? _mapFormat(String? type) => switch (type) {
    'PQ' => Quality.q128k,
    'HQ' => Quality.q320k,
    'SQ' => Quality.flac,
    'ZQ24' => Quality.flac24bit,
    _ => null,
  };

  num? _asNum(Object? v) => switch (v) {
    num n => n,
    String s => num.tryParse(s),
    _ => null,
  };
}
