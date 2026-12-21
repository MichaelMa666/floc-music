import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import '../audiobook_source.dart';

/// Low-level HTTP client for 蜻蜓FM (qtfm.cn).
///
/// Unlike the scraped sites, qtfm exposes plain JSON APIs (the same ones its
/// web player at www.qtfm.cn calls), so there is no HTML parsing and no
/// anti-bot guard:
///
///   * search:   `search.qtfm.cn/v3/search?k=…&include=channel_ondemand`
///   * channel:  `i.qtfm.cn/capi/v3/channel/{cid}` → meta + list `version`
///   * programs: `i.qtfm.cn/capi/channel/{cid}/programs/{version}?curpage=…`
///   * audio:    `audio.qtfm.cn/audiostream/redirect/{cid}/{pid}?…&sign=…`,
///               a 302 to a time-limited CDN `.m4a`. The `sign` is an
///               HMAC-MD5 of the path+query, ported from the web player's
///               bundle (`_makeItem`). Paid programs answer 401 instead.
class QtfmClient {
  QtfmClient({required Dio dio}) : _dio = dio;

  final Dio _dio;

  static const String apiBase = 'https://i.qtfm.cn/capi';
  static const String searchBase = 'https://search.qtfm.cn';
  static const String audioBase = 'https://audio.qtfm.cn';

  /// HMAC key the web player signs audiostream URLs with.
  static const String _signKey = '7l8CZ)SgZgM_bkrw';

  /// Non-browser UA — consistent with the other sources and avoids CDN
  /// rules that police "browser" UAs with a non-browser TLS fingerprint.
  static const String _ua = 'floc_music/1.0';

  static const _maxAttempts = 2;

  /// GET [url] and decode its JSON object body.
  Future<Map<String, dynamic>> getJson(String url) {
    return _withRetry(() async {
      final resp = await _dio.get<String>(
        url,
        options: Options(
          responseType: ResponseType.plain,
          headers: {'User-Agent': _ua, 'Accept': 'application/json'},
        ),
      );
      final code = resp.statusCode ?? 0;
      if (code >= 400) {
        throw QtfmException('音源请求失败（HTTP $code）', statusCode: code);
      }
      try {
        final decoded = jsonDecode(resp.data ?? '');
        if (decoded is Map<String, dynamic>) return decoded;
      } on FormatException {
        // fall through
      }
      throw const QtfmException('接口返回解析失败');
    });
  }

  /// Build the signed `audiostream/redirect` URL for [channelId]/[programId],
  /// exactly as the web player does (anonymous: empty token / qingting_id).
  static String signedStreamUrl(
    String channelId,
    String programId, {
    DateTime? now,
  }) {
    final t = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final path =
        '/audiostream/redirect/$channelId/$programId'
        '?access_token=&device_id=MOBILESITE&qingting_id=&t=$t';
    final sign = Hmac(md5, utf8.encode(_signKey)).convert(utf8.encode(path));
    return '$audioBase$path&sign=$sign';
  }

  /// Follow the signed redirect by hand and return the final CDN URL. Doing
  /// the hop ourselves (instead of handing the redirect URL to the player)
  /// surfaces "paid / not purchased" as a clear, non-retryable error and gives
  /// the cache a URL whose path carries the real `.m4a` extension.
  Future<String> resolveStream(String channelId, String programId) {
    return _withRetry(() async {
      final resp = await _dio.get<String>(
        signedStreamUrl(channelId, programId),
        options: Options(
          responseType: ResponseType.plain,
          followRedirects: false,
          validateStatus: (s) => s != null && s < 500,
          headers: {'User-Agent': _ua},
        ),
      );
      final code = resp.statusCode ?? 0;
      final location = resp.headers.value('location');
      if (code >= 300 &&
          code < 400 &&
          location != null &&
          location.isNotEmpty) {
        return location;
      }
      if (code == 401 || code == 403) {
        // e.g. {"errorno":2007,"errormsg":"用户未购买"}
        throw QtfmException(
          '付费节目，需蜻蜓FM会员，暂不支持播放',
          statusCode: code,
          retryable: false,
        );
      }
      if (code == 404) {
        throw const QtfmException(
          '该集暂无可用音源',
          statusCode: 404,
          retryable: false,
        );
      }
      throw QtfmException('解析音频地址失败（HTTP $code）', statusCode: code);
    });
  }

  Future<T> _withRetry<T>(Future<T> Function() run) async {
    DioException? lastError;
    for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
      try {
        return await run();
      } on QtfmException {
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

  QtfmException _networkException(DioException error) {
    final code = error.response?.statusCode;
    if (code != null) {
      return QtfmException('音源请求失败（HTTP $code）', statusCode: code);
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const QtfmException('连接音源超时，请稍后重试');
    }
    if (error.type == DioExceptionType.connectionError) {
      return const QtfmException('无法连接音源服务，请检查网络后重试');
    }
    return const QtfmException('音源请求失败，请稍后重试');
  }
}

class QtfmException extends AudiobookException {
  const QtfmException(super.message, {super.statusCode, super.retryable});
}
