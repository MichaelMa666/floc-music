import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../audiobook_source.dart';

/// Low-level HTTP client for ting55.com (恋听网).
///
/// Unlike ting39 there is no anti-bot guard to solve — pages are plain HTML.
/// The catch is that the origin is flaky (frequent connect/receive timeouts),
/// so every hop retries a couple of times before giving up. A desktop UA is
/// used because the mobile host (m.ting55.com) serves a different markup.
///
/// Two shapes are needed: [getHtml] for the book / play pages, and [postForm]
/// for the `/nlinka` endpoint that hands back the signed audio URL.
class Ting55Client {
  Ting55Client({required Dio dio, this.baseUrl = 'https://ting55.com'})
    : _dio = dio;

  final Dio _dio;
  final String baseUrl;

  static const String _ua =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

  static const _maxAttempts = 3;

  /// GET [url] and return its HTML. [referer] is sent for the play page hop.
  Future<String> getHtml(String url, {String? referer}) async {
    return _withRetry(() async {
      final resp = await _dio.get<String>(
        url,
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 20),
          headers: {
            'User-Agent': _ua,
            'Accept':
                'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
            'Referer': referer ?? '$baseUrl/',
          },
        ),
      );
      _check(resp);
      return resp.data ?? '';
    });
  }

  /// POST form-encoded [data] to [path] (e.g. `/nlinka`) with the ajax headers
  /// the site's player sends, and decode the JSON response.
  Future<Map<String, dynamic>> postForm(
    String path, {
    required Map<String, String> data,
    required Map<String, String> headers,
    String? referer,
  }) async {
    return _withRetry(() async {
      final resp = await _dio.post<String>(
        '$baseUrl$path',
        data: data,
        options: Options(
          responseType: ResponseType.plain,
          contentType: Headers.formUrlEncodedContentType,
          receiveTimeout: const Duration(seconds: 20),
          headers: {
            'User-Agent': _ua,
            'X-Requested-With': 'XMLHttpRequest',
            'Referer': referer ?? '$baseUrl/',
            ...headers,
          },
        ),
      );
      _check(resp);
      final body = resp.data ?? '';
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) return decoded;
        throw const Ting55Exception('接口返回格式异常');
      } on FormatException {
        throw const Ting55Exception('接口返回解析失败');
      }
    });
  }

  /// Fetch the first byte of a resolved audio [url] to tell a dead link apart
  /// from a slow or incompatible stream. Many older ting55 books point at
  /// kaolafm object-storage files that have since been deleted (404
  /// NoSuchKey), which the player would otherwise report as a vague load
  /// failure after several retries. Only a definite "gone" answer throws;
  /// network trouble while probing is ignored so playback still gets a try.
  Future<void> ensureAudioAvailable(String url) async {
    final Response<dynamic> resp;
    try {
      resp = await _dio.get<dynamic>(
        url,
        options: Options(
          responseType: ResponseType.stream,
          receiveTimeout: const Duration(seconds: 10),
          validateStatus: (_) => true,
          headers: {'User-Agent': _ua, 'Range': 'bytes=0-0'},
        ),
      );
    } on DioException {
      return;
    }
    final body = resp.data;
    if (body is ResponseBody) {
      // Drop the stream; only the status matters.
      unawaited(body.stream.drain<void>().catchError((_) {}));
    }
    final code = resp.statusCode ?? 0;
    final storageGone = code == 403 && resp.headers.value('x-oss-ec') != null;
    if (code == 404 || code == 410 || storageGone) {
      throw Ting55Exception(
        '该集音频在恋听网已失效，请换个源搜索',
        statusCode: code,
        retryable: false,
      );
    }
  }

  Future<T> _withRetry<T>(Future<T> Function() run) async {
    Object? lastError;
    for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
      try {
        return await run();
      } on Ting55Exception {
        rethrow; // an HTTP-status error won't fix itself by retrying
      } on DioException catch (e) {
        lastError = e;
        if (attempt < _maxAttempts) {
          await Future.delayed(Duration(milliseconds: 500 * attempt));
        }
      }
    }
    if (lastError is DioException) {
      throw _networkException(lastError);
    }
    throw Ting55Exception('音源请求失败，请稍后重试');
  }

  Ting55Exception _networkException(DioException error) {
    final code = error.response?.statusCode;
    if (code == 503) {
      return const Ting55Exception('音源服务暂时不可用（503），请稍后重试', statusCode: 503);
    }
    if (code != null && code >= 500) {
      return Ting55Exception('音源服务异常（$code），请稍后重试', statusCode: code);
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const Ting55Exception('连接音源超时，请稍后重试');
    }
    if (error.type == DioExceptionType.connectionError) {
      return const Ting55Exception('无法连接音源服务，请检查网络后重试');
    }
    if (code != null) {
      return Ting55Exception('音源请求失败（HTTP $code）', statusCode: code);
    }
    return const Ting55Exception('音源请求失败，请稍后重试');
  }

  void _check(Response resp) {
    final code = resp.statusCode ?? 0;
    if (code >= 400) throw Ting55Exception('HTTP $code', statusCode: code);
  }
}

class Ting55Exception extends AudiobookException {
  const Ting55Exception(super.message, {super.statusCode, super.retryable});
}
