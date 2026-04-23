import 'dart:convert';

import 'package:dio/dio.dart';

import '../../internal/format.dart';
import '../../types.dart';
import 'crypto.dart';

/// KG lyric fetcher. Two-step: `lyrics.kugou.com/search` returns candidate
/// `{id, accessKey, fmt}`, `/download` returns the body (either base64 LRC or
/// base64-encoded KRC which needs XOR+zlib decoding).
///
/// Mirrors lx-music `src/utils/musicSdk/kg/lyric.js`.
class KgLyric {
  static const _searchEndpoint = 'http://lyrics.kugou.com/search';
  static const _downloadEndpoint = 'http://lyrics.kugou.com/download';
  static const _maxRetries = 6;

  static const _headers = {
    'KG-RC': '1',
    'KG-THash': 'expand_search_manager.cpp:852736169:451',
    'User-Agent': 'KuGou2012-9020-ExpandSearchManager',
  };

  final Dio _dio;
  const KgLyric(this._dio);

  Future<LyricInfo> getLyric(
    MusicInfo info, {
    CancelToken? cancel,
  }) async {
    if (info.meta is! MusicInfoMetaKg) {
      throw ArgumentError('KgLyric requires MusicInfoMetaKg, got ${info.meta.runtimeType}');
    }
    final meta = info.meta as MusicInfoMetaKg;
    final timeLength = info.interval?.inSeconds ?? 0;
    final candidate = await _searchLyric(
      info.name,
      meta.hash,
      timeLength,
      cancel: cancel,
    );
    if (candidate == null) return LyricInfo.empty;
    return _downloadLyric(
      id: candidate.id,
      accessKey: candidate.accessKey,
      fmt: candidate.fmt,
      cancel: cancel,
    );
  }

  Future<_LyricCandidate?> _searchLyric(
    String name,
    String hash,
    int timeLength, {
    CancelToken? cancel,
  }) async {
    for (var attempt = 0; attempt <= _maxRetries; attempt++) {
      try {
        final resp = await _dio.getUri<Map<String, dynamic>>(
          Uri.parse(_searchEndpoint).replace(
            queryParameters: {
              'ver': '1',
              'man': 'yes',
              'client': 'pc',
              'keyword': name,
              'hash': hash,
              'timelength': '$timeLength',
              'lrctxt': '1',
            },
          ),
          options: Options(headers: _headers),
          cancelToken: cancel,
        );
        final body = resp.data;
        if (body == null) continue;
        final candidates = body['candidates'];
        if (candidates is! List || candidates.isEmpty) return null;
        final first = candidates[0] as Map;
        final krcType = first['krctype'];
        final contentType = first['contenttype'];
        final fmt = (krcType == 1 && contentType != 1) ? 'krc' : 'lrc';
        return _LyricCandidate(
          id: first['id'].toString(),
          accessKey: first['accesskey'].toString(),
          fmt: fmt,
        );
      } on DioException catch (e) {
        if (CancelToken.isCancel(e)) rethrow;
        if (attempt == _maxRetries) {
          throw NetworkSearchException(
            MusicSource.kg,
            'kg lyric search failed: $e',
            cause: e,
          );
        }
      }
    }
    return null;
  }

  Future<LyricInfo> _downloadLyric({
    required String id,
    required String accessKey,
    required String fmt,
    CancelToken? cancel,
  }) async {
    for (var attempt = 0; attempt <= _maxRetries; attempt++) {
      try {
        final resp = await _dio.getUri<Map<String, dynamic>>(
          Uri.parse(_downloadEndpoint).replace(
            queryParameters: {
              'ver': '1',
              'client': 'pc',
              'id': id,
              'accesskey': accessKey,
              'fmt': fmt,
              'charset': 'utf8',
            },
          ),
          options: Options(headers: _headers),
          cancelToken: cancel,
        );
        final body = resp.data;
        if (body == null) continue;
        final responseFmt = body['fmt']?.toString();
        final content = body['content']?.toString() ?? '';
        switch (responseFmt) {
          case 'krc':
            final decoded = decodeKrcLyric(content);
            return parseKrcLyric(decoded);
          case 'lrc':
            return LyricInfo(lyric: utf8.decode(base64.decode(content)));
          default:
            throw FormatException('unknown kg lyric fmt: $responseFmt');
        }
      } on DioException catch (e) {
        if (CancelToken.isCancel(e)) rethrow;
        if (attempt == _maxRetries) {
          throw NetworkSearchException(
            MusicSource.kg,
            'kg lyric download failed: $e',
            cause: e,
          );
        }
      }
    }
    return LyricInfo.empty;
  }
}

class _LyricCandidate {
  final String id;
  final String accessKey;
  final String fmt;
  const _LyricCandidate({
    required this.id,
    required this.accessKey,
    required this.fmt,
  });
}

/// Parse a decrypted KRC payload into lyric / tlyric / rlyric / lxlyric.
///
/// KRC format: each line is `[offsetMs,durationMs]<charOff,charDur,0>char...`.
/// We convert the `[offset,duration]` header to a standard `[mm:ss.ms]` LRC
/// timestamp, strip per-char timing for `lyric`, keep them for `lxlyric`.
///
/// Optional `[language:base64json]` header carries translation (type 1) /
/// romanization (type 0) arrays aligned by line index.
///
/// Mirrors lx-music `src/utils/musicSdk/kg/lyric.js:parseLyric`.
LyricInfo parseKrcLyric(String raw) {
  var str = raw.replaceAll('\r', '');

  // Drop leading "[id:$xxx]\n" header lx strips.
  final headExp = RegExp(r'^.*\[id:\$\w+\]\n');
  if (headExp.hasMatch(str)) {
    str = str.replaceFirst(headExp, '');
  }

  // Translation / romanization: base64-encoded JSON of {content: [{type, lyricContent: [[...]]}]}.
  final langRe = RegExp(r'\[language:([\w=\\/+]+)\]');
  final langMatch = langRe.firstMatch(str);
  List<List<dynamic>>? rlyricLines;
  List<List<dynamic>>? tlyricLines;
  if (langMatch != null) {
    str = str.replaceFirst(
      RegExp(r'\[language:[\w=\\/+]+\]\n'),
      '',
    );
    try {
      final decoded = utf8.decode(base64.decode(langMatch.group(1)!));
      final json = jsonDecode(decoded) as Map;
      final content = json['content'];
      if (content is List) {
        for (final item in content) {
          if (item is! Map) continue;
          final type = item['type'];
          final payload = item['lyricContent'];
          if (payload is! List) continue;
          final lines = payload
              .map((line) => line is List ? line : <dynamic>[])
              .toList();
          if (type == 0) rlyricLines = lines;
          if (type == 1) tlyricLines = lines;
        }
      }
    } catch (_) {
      // Malformed language block — ignore, we still have the main lyric.
    }
  }

  // Rewrite each line header [offsetMs,durationMs] -> [mm:ss.ms].
  final headerRe = RegExp(r'\[((\d+),\d+)\].*');
  var idx = 0;
  final lxBuilder = StringBuffer();
  final rlyricOut = <String>[];
  final tlyricOut = <String>[];
  var cursor = 0;
  for (final m in headerRe.allMatches(str)) {
    if (m.start > cursor) {
      lxBuilder.write(str.substring(cursor, m.start));
    }
    final lineText = m.group(0)!;
    final rawPair = m.group(1)!; // "offset,duration"
    final offsetMs = int.parse(m.group(2)!);
    final timeStr = _formatLrcTimestamp(offsetMs);

    if (rlyricLines != null && idx < rlyricLines.length) {
      rlyricOut.add('[$timeStr]${rlyricLines[idx].join('')}');
    }
    if (tlyricLines != null && idx < tlyricLines.length) {
      tlyricOut.add('[$timeStr]${tlyricLines[idx].join('')}');
    }

    lxBuilder.write(lineText.replaceFirst(rawPair, timeStr));
    cursor = m.end;
    idx += 1;
  }
  if (cursor < str.length) {
    lxBuilder.write(str.substring(cursor));
  }

  var lxlyric = lxBuilder.toString();
  // Collapse <off,dur,extra> into <off,dur>.
  lxlyric = lxlyric.replaceAllMapped(
    RegExp(r'<(\d+,\d+),\d+>'),
    (m) => '<${m.group(1)}>',
  );
  lxlyric = decodeName(lxlyric);

  // Strip all per-char timing to produce the plain LRC.
  final lyric = lxlyric.replaceAll(RegExp(r'<\d+,\d+>'), '');

  return LyricInfo(
    lyric: lyric,
    tlyric: tlyricOut.isEmpty ? null : decodeName(tlyricOut.join('\n')),
    rlyric: rlyricOut.isEmpty ? null : decodeName(rlyricOut.join('\n')),
    lxlyric: lxlyric,
  );
}

String _formatLrcTimestamp(int offsetMs) {
  final ms = offsetMs % 1000;
  final totalSec = offsetMs ~/ 1000;
  final m = (totalSec ~/ 60).toString().padLeft(2, '0');
  final s = (totalSec % 60).toString().padLeft(2, '0');
  return '$m:$s.$ms';
}
