import 'package:dio/dio.dart';

import '../../internal/format.dart';
import '../../types.dart';
import 'crypto.dart';

/// 网易云 (wy) song-search endpoint (EAPI-signed POST).
///
/// Mirrors lx-music `src/utils/musicSdk/wy/musicSearch.js` +
/// `wy/utils/index.js:eapiRequest`.
class WyMusicSearch {
  static const _eapiUrl = '/api/search/song/list/page';
  static const _postUrl = 'http://interface.music.163.com/eapi/batch';
  static const _maxRetries = 3;

  final Dio _dio;
  const WyMusicSearch(this._dio);

  Future<SearchResult> search(
    String keyword, {
    int page = 1,
    int limit = 30,
    CancelToken? cancel,
  }) async {
    Object? lastError;
    for (var attempt = 0; attempt < _maxRetries; attempt++) {
      try {
        final payload = <String, dynamic>{
          'keyword': keyword,
          'needCorrect': '1',
          'channel': 'typing',
          'offset': limit * (page - 1),
          'scene': 'normal',
          'total': page == 1,
          'limit': limit,
        };
        final form = eapiForm(_eapiUrl, payload);
        final resp = await _dio.postUri<Map<String, dynamic>>(
          Uri.parse(_postUrl),
          data: form,
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            headers: const {
              'User-Agent':
                  'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36',
              'origin': 'https://music.163.com',
            },
          ),
          cancelToken: cancel,
        );
        final body = resp.data;
        if (body == null) {
          lastError = 'empty body';
          continue;
        }
        final code = (body['code'] as num?)?.toInt();
        if (code != 200) {
          lastError = 'code=$code';
          continue;
        }
        final data = body['data'];
        if (data is! Map) {
          lastError = 'missing data';
          continue;
        }
        final resources = data['resources'];
        final list = resources is List ? _handleResult(resources) : <MusicInfo>[];
        final total = (data['totalCount'] as num?)?.toInt() ?? 0;
        final allPage = limit > 0 ? (total / limit).ceil() : 1;
        return SearchResult(
          source: MusicSource.wy,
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
      MusicSource.wy,
      'wy search failed after $_maxRetries attempts: $lastError',
      cause: lastError is Object ? lastError : null,
    );
  }

  List<MusicInfo> _handleResult(List<dynamic> raw) {
    final out = <MusicInfo>[];
    for (final resource in raw) {
      if (resource is! Map) continue;
      final base = resource['baseInfo'];
      if (base is! Map) continue;
      final item = base['simpleSongData'];
      if (item is! Map) continue;
      final parsed = _parseItem(item);
      if (parsed != null) out.add(parsed);
    }
    return out;
  }

  MusicInfo? _parseItem(Map item) {
    final idRaw = item['id'];
    if (idRaw == null) return null;
    final songId = idRaw.toString();

    final qualities = <MusicQuality>[];
    final privilege = item['privilege'];
    final maxBrLevel = privilege is Map ? privilege['maxBrLevel']?.toString() : null;
    final maxbr = privilege is Map
        ? (privilege['maxbr'] as num?)?.toInt()
        : null;

    if (maxBrLevel == 'hires') {
      final hr = item['hr'];
      qualities.add(
        MusicQuality(
          quality: Quality.flac24bit,
          formattedSize: hr is Map ? _size(hr['size']) : null,
        ),
      );
    }
    // lx intentionally falls through the switch so higher maxbr yields every
    // lower quality too. Mirror the cascade explicitly.
    if (maxbr != null) {
      if (maxbr >= 999000) {
        final sq = item['sq'];
        qualities.add(
          MusicQuality(
            quality: Quality.flac,
            formattedSize: sq is Map ? _size(sq['size']) : null,
          ),
        );
      }
      if (maxbr >= 320000) {
        final h = item['h'];
        qualities.add(
          MusicQuality(
            quality: Quality.q320k,
            formattedSize: h is Map ? _size(h['size']) : null,
          ),
        );
      }
      if (maxbr >= 128000) {
        final l = item['l'];
        qualities.add(
          MusicQuality(
            quality: Quality.q128k,
            formattedSize: l is Map ? _size(l['size']) : null,
          ),
        );
      }
    }
    final reversed = qualities.reversed.toList();

    final al = item['al'];
    final albumName = al is Map ? al['name']?.toString() ?? '' : '';
    final albumId = al is Map ? al['id']?.toString() : null;
    final picUrl = al is Map ? al['picUrl']?.toString() : null;

    final dtMs = (item['dt'] as num?)?.toInt();
    final interval = dtMs == null || dtMs <= 0
        ? null
        : Duration(milliseconds: dtMs);

    // `fee != 0` ⇒ VIP / album-only / paid track. The lxmusicapi proxy
    // (without VIP cookies) only returns a 30-second preview for these,
    // so flag the song so the resolver can hop to a non-wy source first.
    final fee = (item['fee'] as num?)?.toInt() ?? 0;
    final noCopy = item['noCopyrightRcmd'];
    final vipOnly = fee != 0 || noCopy != null;

    return MusicInfo(
      id: MusicInfo.buildId(MusicSource.wy, songId),
      name: decodeName(item['name']?.toString()),
      singer: formatSingerName(item['ar']),
      source: MusicSource.wy,
      interval: interval,
      meta: MusicInfoMetaOnline(
        songId: songId,
        albumName: decodeName(albumName),
        albumId: albumId,
        picUrl: picUrl == null || picUrl.isEmpty ? null : picUrl,
        qualities: reversed,
        vipOnly: vipOnly,
      ),
    );
  }

  String? _size(Object? raw) {
    if (raw == null) return null;
    final n = raw is num ? raw : num.tryParse(raw.toString());
    if (n == null) return null;
    return sizeFormate(n);
  }
}
