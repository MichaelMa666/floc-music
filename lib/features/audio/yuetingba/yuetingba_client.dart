import 'dart:convert';

import 'package:dio/dio.dart';

import '../audiobook_source.dart';

/// Low-level HTTP client for 悦听吧 (www.yuetingba.cn).
///
/// The site is plain HTTP (no TLS, no anti-bot guard on the API). Search and
/// book detail are server-rendered HTML; the episode list and audio URL come
/// from the JSON endpoints its web player (`/js/ting-player.min.js`) calls:
///
///   * catalog: `/api/app/docs-listen/ting-catalog/{bookId}?skip=…&take=…`
///              → `{total, items:[{id, tingNo, title}]}`
///   * audio:   `/api/app/docs-listen/{tingId}/audio-url` → the signed,
///              time-limited mp3 URL as plain text. Answers 429 with
///              `{retryAfter, limit, window}` when switching too fast.
class YuetingbaClient {
  YuetingbaClient({required Dio dio, String? deviceId})
    : _dio = dio,
      // The web player sends a per-browser id (a ms timestamp kept in
      // localStorage) as `X-Ytb-Device`; one stable id per app run matches.
      _deviceId = deviceId ?? DateTime.now().millisecondsSinceEpoch.toString();

  final Dio _dio;
  final String _deviceId;

  static const String base = 'http://www.yuetingba.cn';

  /// Non-browser UA, consistent with the other sources.
  static const String _ua = 'floc_music/1.0';

  static const _maxAttempts = 2;

  /// GET a server-rendered page.
  Future<String> getHtml(String url) => _withRetry(() async {
    final resp = await _get(url, accept: 'text/html');
    final code = resp.statusCode ?? 0;
    if (code >= 400) {
      throw YuetingbaException('音源请求失败（HTTP $code）', statusCode: code);
    }
    return resp.data ?? '';
  });

  /// GET a JSON object endpoint.
  Future<Map<String, dynamic>> getJson(String url) => _withRetry(() async {
    final resp = await _get(url, accept: 'application/json');
    final code = resp.statusCode ?? 0;
    if (code >= 400) {
      throw YuetingbaException('音源请求失败（HTTP $code）', statusCode: code);
    }
    try {
      final decoded = jsonDecode(resp.data ?? '');
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // fall through
    }
    throw const YuetingbaException('接口返回解析失败');
  });

  /// Resolve the playable mp3 URL for episode [tingId].
  Future<String> audioUrl(String tingId) => _withRetry(() async {
    final resp = await _get(
      '$base/api/app/docs-listen/${Uri.encodeComponent(tingId)}/audio-url',
      accept: '*/*',
      headers: {'X-Ytb-Device': _deviceId},
    );
    final code = resp.statusCode ?? 0;
    final body = (resp.data ?? '').trim();
    if (code == 429) {
      final retryAfter = _retryAfter(body);
      throw YuetingbaException(
        retryAfter == null ? '切换太频繁，请稍后再试' : '切换太频繁，请 $retryAfter 秒后再试',
        statusCode: code,
        retryable: false,
      );
    }
    if (code == 404) {
      throw const YuetingbaException(
        '该集暂无可用音源',
        statusCode: 404,
        retryable: false,
      );
    }
    if (code >= 400) {
      throw YuetingbaException('解析音频地址失败（HTTP $code）', statusCode: code);
    }
    final url = parseAudioUrlBody(body);
    if (url == null) throw const YuetingbaException('解析音频地址失败');
    return url;
  });

  /// The endpoint answers the bare URL as text; the player also accepts a
  /// JSON string or `{"url": …}`, so do the same. The path carries raw CJK
  /// directory names, which [Uri] percent-encodes for the player.
  static String? parseAudioUrlBody(String body) {
    var s = body.trim();
    if (s.startsWith('"') || s.startsWith('{')) {
      try {
        final decoded = jsonDecode(s);
        s = decoded is String
            ? decoded
            : decoded is Map
            ? (decoded['url']?.toString() ?? '')
            : '';
      } on FormatException {
        return null;
      }
    }
    if (!s.startsWith('http')) return null;
    return Uri.parse(s).toString();
  }

  static int? _retryAfter(String body) {
    try {
      final j = jsonDecode(body);
      if (j is Map) {
        final v = j['retryAfter'];
        return v is num ? v.round() : int.tryParse('$v');
      }
    } on FormatException {
      // ignore
    }
    return null;
  }

  Future<Response<String>> _get(
    String url, {
    required String accept,
    Map<String, String> headers = const {},
  }) => _dio.get<String>(
    url,
    options: Options(
      responseType: ResponseType.plain,
      validateStatus: (s) => s != null && s < 500,
      headers: {'User-Agent': _ua, 'Accept': accept, ...headers},
    ),
  );

  Future<T> _withRetry<T>(Future<T> Function() run) async {
    DioException? lastError;
    for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
      try {
        return await run();
      } on YuetingbaException {
        rethrow; // a definite answer from the server won't change on retry
      } on DioException catch (e) {
        lastError = e;
        if (attempt < _maxAttempts) {
          await Future.delayed(Duration(milliseconds: 400 * attempt));
        }
      }
    }
    throw _networkException(lastError!);
  }

  YuetingbaException _networkException(DioException error) {
    final code = error.response?.statusCode;
    if (code != null) {
      return YuetingbaException('音源请求失败（HTTP $code）', statusCode: code);
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const YuetingbaException('连接音源超时，请稍后重试');
    }
    if (error.type == DioExceptionType.connectionError) {
      return const YuetingbaException('无法连接音源服务，请检查网络后重试');
    }
    return const YuetingbaException('音源请求失败，请稍后重试');
  }
}

class YuetingbaException extends AudiobookException {
  const YuetingbaException(super.message, {super.statusCode, super.retryable});
}
