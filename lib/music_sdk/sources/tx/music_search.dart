import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';

import '../../internal/format.dart';
import '../../types.dart';
import 'crypto.dart';

/// QQ 音乐 (tx) song-search endpoint.
///
/// Mirrors lx-music `src/utils/musicSdk/tx/musicSearch.js`.
class TxMusicSearch {
  static const _endpoint = 'https://u.y.qq.com/cgi-bin/musics.fcg';
  static const _maxRetries = 6;

  final Dio _dio;
  final Random _random;

  TxMusicSearch(Dio dio, {Random? random})
      : _dio = dio,
        _random = random ?? Random();

  Future<SearchResult> search(
    String keyword, {
    int page = 1,
    int limit = 50,
    CancelToken? cancel,
  }) async {
    Object? lastError;
    for (var attempt = 0; attempt < _maxRetries; attempt++) {
      try {
        final payload = _buildPayload(keyword, page, limit);
        final sign = zzcSign(jsonEncode(payload));
        final resp = await _dio.postUri<Map<String, dynamic>>(
          Uri.parse(_endpoint).replace(queryParameters: {'sign': sign}),
          options: Options(
            headers: const {
              'User-Agent': 'QQMusic 14090508(android 12)',
              'Content-Type': 'application/json',
            },
          ),
          data: payload,
          cancelToken: cancel,
        );
        final body = resp.data;
        if (body == null) {
          lastError = 'empty body';
          continue;
        }
        final req = body['req'];
        if (req is! Map) {
          lastError = 'missing req';
          continue;
        }
        final code = (body['code'] as num?)?.toInt();
        final reqCode = (req['code'] as num?)?.toInt();
        if (code != 0 || reqCode != 0) {
          lastError = 'code=$code reqCode=$reqCode';
          continue;
        }
        final data = req['data'];
        if (data is! Map) {
          lastError = 'missing data';
          continue;
        }
        final rawBody = data['body'];
        final meta = data['meta'];
        final items = rawBody is Map ? rawBody['item_song'] : null;
        final list = items is List ? _handleResult(items) : <MusicInfo>[];
        final total = (meta is Map
                ? (meta['estimate_sum'] as num?)?.toInt()
                : null) ??
            list.length;
        final allPage = limit > 0 ? (total / limit).ceil() : 1;
        return SearchResult(
          source: MusicSource.tx,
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
      MusicSource.tx,
      'tx search failed after $_maxRetries attempts: $lastError',
      cause: lastError is Object ? lastError : null,
    );
  }

  Map<String, dynamic> _buildPayload(String keyword, int page, int limit) {
    // Mirrors lx-music tx/musicSearch.js:13-61 — most fields are hardcoded
    // device identifiers that the API tolerates as zeros.
    return {
      'comm': {
        'ct': '11',
        'cv': '14090508',
        'v': '14090508',
        'tmeAppID': 'qqmusic',
        'phonetype': 'EBG-AN10',
        'deviceScore': '553.47',
        'devicelevel': '50',
        'newdevicelevel': '20',
        'rom': 'HuaWei/EMOTION/EmotionUI_14.2.0',
        'os_ver': '12',
        'OpenUDID': '0',
        'OpenUDID2': '0',
        'QIMEI36': '0',
        'udid': '0',
        'chid': '0',
        'aid': '0',
        'oaid': '0',
        'taid': '0',
        'tid': '0',
        'wid': '0',
        'uid': '0',
        'sid': '0',
        'modeSwitch': '6',
        'teenMode': '0',
        'ui_mode': '2',
        'nettype': '1020',
        'v4ip': '',
      },
      'req': {
        'module': 'music.search.SearchCgiService',
        'method': 'DoSearchForQQMusicMobile',
        'param': {
          'search_type': 0,
          'searchid': _searchId(),
          'query': keyword,
          'page_num': page,
          'num_per_page': limit,
          'highlight': 0,
          'nqc_flag': 0,
          'multi_zhida': 0,
          'cat': 2,
          'grp': 1,
          'sin': 0,
          'sem': 0,
        },
      },
    };
  }

  String _searchId() {
    // lx uses Math.random().toString().slice(2) — same spirit, 16 digits.
    final sb = StringBuffer();
    for (var i = 0; i < 16; i++) {
      sb.write(_random.nextInt(10));
    }
    return sb.toString();
  }

  List<MusicInfo> _handleResult(List<dynamic> raw) {
    final out = <MusicInfo>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final parsed = _parseItem(item);
      if (parsed != null) out.add(parsed);
    }
    return out;
  }

  MusicInfo? _parseItem(Map item) {
    final file = item['file'];
    if (file is! Map) return null;
    final strMediaMid = file['media_mid']?.toString();
    if (strMediaMid == null || strMediaMid.isEmpty) return null;

    final songmid = item['mid']?.toString();
    if (songmid == null || songmid.isEmpty) return null;

    final qualities = <MusicQuality>[];
    void addQ(Quality q, Object? size) {
      if (size == null) return;
      final n = size is num ? size : num.tryParse(size.toString());
      if (n == null || n == 0) return;
      qualities.add(MusicQuality(quality: q, formattedSize: sizeFormate(n)));
    }

    addQ(Quality.q128k, file['size_128mp3']);
    addQ(Quality.q320k, file['size_320mp3']);
    addQ(Quality.flac, file['size_flac']);
    addQ(Quality.flac24bit, file['size_hires']);

    final album = item['album'];
    final albumName = album is Map ? album['name']?.toString() ?? '' : '';
    final albumMid = album is Map ? album['mid']?.toString() ?? '' : '';

    final singers = item['singer'];
    final picUrl = _buildPicUrl(albumMid, singers);

    final innerSongId = (item['id'] as num?)?.toInt();
    final titleExtra = item['title_extra']?.toString() ?? '';
    final name = decodeName(item['name']?.toString()) +
        (titleExtra.isEmpty ? '' : decodeName(titleExtra));

    return MusicInfo(
      id: MusicInfo.buildId(MusicSource.tx, songmid),
      name: name,
      singer: formatSingerName(singers),
      source: MusicSource.tx,
      interval: durationFromSeconds(item['interval']),
      meta: MusicInfoMetaTx(
        songId: songmid,
        albumName: decodeName(albumName),
        albumMid: albumMid.isEmpty ? null : albumMid,
        albumId: null,
        picUrl: picUrl,
        qualities: qualities,
        strMediaMid: strMediaMid,
        innerSongId: innerSongId,
      ),
    );
  }

  String? _buildPicUrl(String albumMid, Object? singers) {
    if (albumMid.isNotEmpty && albumMid != '空') {
      return 'https://y.gtimg.cn/music/photo_new/T002R500x500M000$albumMid.jpg';
    }
    if (singers is List && singers.isNotEmpty) {
      final first = singers.first;
      if (first is Map) {
        final mid = first['mid']?.toString();
        if (mid != null && mid.isNotEmpty) {
          return 'https://y.gtimg.cn/music/photo_new/T001R500x500M000$mid.jpg';
        }
      }
    }
    return null;
  }
}
