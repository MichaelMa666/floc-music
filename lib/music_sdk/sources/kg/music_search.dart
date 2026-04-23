import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../internal/format.dart';
import '../../types.dart';

/// KG song-search endpoint + response parser.
///
/// Mirrors lx-music `src/utils/musicSdk/kg/musicSearch.js`.
class KgMusicSearch {
  static const _endpoint = 'https://songsearch.kugou.com/song_search_v2';
  static const _maxRetries = 3;

  final Dio _dio;
  const KgMusicSearch(this._dio);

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
              'keyword': keyword,
              'page': '$page',
              'pagesize': '$limit',
              'userid': '0',
              'clientver': '',
              'platform': 'WebFilter',
              'filter': '2',
              'iscorrection': '1',
              'privilege_filter': '0',
              'area_code': '1',
            },
          ),
          cancelToken: cancel,
        );
        final body = resp.data;
        if (body == null) {
          lastError = 'empty body';
          continue;
        }
        final errorCode = body['error_code'];
        if (errorCode != 0) {
          lastError = 'error_code=$errorCode';
          continue;
        }
        final data = body['data'];
        if (data is! Map) {
          lastError = 'missing data';
          continue;
        }
        final rawList = data['lists'];
        if (rawList is! List) {
          lastError = 'missing lists';
          continue;
        }
        final list = _handleResult(rawList);
        final total = (data['total'] as num?)?.toInt() ?? list.length;
        final allPage = limit > 0 ? (total / limit).ceil() : 1;
        if (kDebugMode && list.isEmpty) {
          debugPrint(
            '[kg] empty result for "$keyword": '
            'total=$total rawListLen=${rawList.length} '
            'errorCode=$errorCode data.keys=${data.keys.toList()} '
            'firstRaw=${rawList.isEmpty ? "(none)" : rawList.first}',
          );
        }
        return SearchResult(
          source: MusicSource.kg,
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
      MusicSource.kg,
      'kg search failed after $_maxRetries attempts: $lastError',
      cause: lastError is Object ? lastError : null,
    );
  }

  List<MusicInfo> _handleResult(List<dynamic> raw) {
    final seen = <String>{};
    final result = <MusicInfo>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final parsed = _filterData(item);
      if (parsed == null) continue;
      final dedupeKey = '${parsed.meta.songId}|'
          '${(parsed.meta as MusicInfoMetaKg).hash}';
      if (seen.add(dedupeKey)) result.add(parsed);

      final grp = item['Grp'];
      if (grp is List) {
        for (final child in grp) {
          if (child is! Map) continue;
          final childParsed = _filterData(child);
          if (childParsed == null) continue;
          // lx uses the parent's key here — likely a bug, but mirrored so the
          // dedupe behavior matches. See lx-music kg/musicSearch.js:76.
          if (seen.add(dedupeKey)) result.add(childParsed);
        }
      }
    }
    return result;
  }

  MusicInfo? _filterData(Map rawData) {
    final audioId = rawData['Audioid']?.toString();
    final fileHash = rawData['FileHash']?.toString();
    if (audioId == null || audioId.isEmpty) return null;
    if (fileHash == null || fileHash.isEmpty) return null;

    final qualities = <MusicQuality>[];
    void addQuality(Quality q, num? size, String? hash) {
      if (size == null || size == 0) return;
      if (hash == null || hash.isEmpty) return;
      qualities.add(
        MusicQuality(
          quality: q,
          formattedSize: sizeFormate(size),
          hash: hash,
        ),
      );
    }

    addQuality(Quality.q128k, rawData['FileSize'] as num?, fileHash);
    addQuality(
      Quality.q320k,
      rawData['HQFileSize'] as num?,
      rawData['HQFileHash']?.toString(),
    );
    addQuality(
      Quality.flac,
      rawData['SQFileSize'] as num?,
      rawData['SQFileHash']?.toString(),
    );
    addQuality(
      Quality.flac24bit,
      rawData['ResFileSize'] as num?,
      rawData['ResFileHash']?.toString(),
    );

    return MusicInfo(
      id: MusicInfo.buildId(MusicSource.kg, audioId),
      name: decodeName(rawData['SongName']?.toString()),
      singer: formatSingerName(rawData['Singers']),
      source: MusicSource.kg,
      interval: durationFromSeconds(rawData['Duration']),
      meta: MusicInfoMetaKg(
        songId: audioId,
        albumName: decodeName(rawData['AlbumName']?.toString()),
        albumId: rawData['AlbumID']?.toString(),
        picUrl: null,
        qualities: qualities,
        hash: fileHash,
      ),
    );
  }
}
