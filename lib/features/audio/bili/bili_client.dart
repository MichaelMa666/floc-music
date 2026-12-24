import 'dart:convert';

import 'package:dio/dio.dart';

import '../audiobook_source.dart';

/// Low-level HTTP client for B站 (bilibili.com), anonymous access only.
///
/// Uses the JSON APIs the website itself calls:
///
///   * visitor id: `/x/frontend/finger/spi` → `buvid3` / `buvid4`, the cookie
///     every logged-out visitor gets. Without it the API answers 412.
///   * search:     `/x/web-interface/search/type?search_type=video`
///   * video:      `/x/web-interface/view?bvid=…` → meta + `pages` (分P)
///   * audio:      `/x/player/playurl?fnval=16` → DASH; audio is its own file,
///                 so no video is ever fetched.
///
/// A 412 / -412 is B站's risk control asking us to back off. It is surfaced as
/// a non-retryable error rather than worked around.
class BiliClient {
  BiliClient({required Dio dio}) : _dio = dio;

  final Dio _dio;
  Future<String>? _visitorCookie;

  static const String apiBase = 'https://api.bilibili.com';

  /// Sent with API calls *and* audio requests: the CDN rejects requests that
  /// lack the bilibili Referer.
  static const Map<String, String> headers = {
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Referer': 'https://www.bilibili.com/',
  };

  static const _maxAttempts = 2;

  /// GET an API [path] and return its `data` object.
  Future<Map<String, dynamic>> getData(
    String path,
    Map<String, Object> query,
  ) async {
    final cookie = await _cookie();
    return _request(path, query, cookie: cookie);
  }

  Future<String> _cookie() async {
    final pending = _visitorCookie ??= _fetchCookie();
    try {
      return await pending;
    } catch (_) {
      _visitorCookie = null; // let the next call try again
      rethrow;
    }
  }

  Future<String> _fetchCookie() async {
    final data = await _request('/x/frontend/finger/spi', const {});
    return 'buvid3=${data['b_3'] ?? ''}; '
        'buvid4=${Uri.encodeComponent('${data['b_4'] ?? ''}')}';
  }

  Future<Map<String, dynamic>> _request(
    String path,
    Map<String, Object> query, {
    String? cookie,
  }) async {
    for (var attempt = 1; ; attempt++) {
      final Response<String> resp;
      try {
        resp = await _dio.get<String>(
          '$apiBase$path',
          queryParameters: query,
          options: Options(
            responseType: ResponseType.plain,
            validateStatus: (_) => true,
            headers: {...headers, 'Cookie': ?cookie},
          ),
        );
      } on DioException catch (e) {
        if (attempt < _maxAttempts) {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          continue;
        }
        throw _networkException(e);
      }
      return _decode(resp);
    }
  }

  static Map<String, dynamic> _decode(Response<String> resp) {
    final status = resp.statusCode ?? 0;
    if (status == 412) throw _blocked;
    if (status >= 400) {
      throw BiliException('B站请求失败（HTTP $status）', statusCode: status);
    }
    Object? json;
    try {
      json = jsonDecode(resp.data ?? '');
    } on FormatException {
      // handled below
    }
    if (json is! Map<String, dynamic>) {
      throw const BiliException('B站返回解析失败');
    }
    final code = json['code'];
    if (code == -412 || code == -352) throw _blocked;
    if (code == -404 || code == 62002 || code == 62004) {
      throw const BiliException('该视频已失效或不可见，请换一个', retryable: false);
    }
    if (code != 0) {
      throw BiliException('B站：${json['message'] ?? '请求失败'}（$code）');
    }
    final data = json['data'];
    if (data is! Map<String, dynamic>) {
      throw const BiliException('B站返回格式异常');
    }
    return data;
  }

  static const _blocked = BiliException(
    'B站暂时限制了访问，请过一会儿再试',
    statusCode: 412,
    retryable: false,
  );

  static BiliException _networkException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const BiliException('连接B站超时，请稍后重试');
      default:
        return const BiliException('无法连接B站，请检查网络后重试');
    }
  }
}

class BiliException extends AudiobookException {
  const BiliException(super.message, {super.statusCode, super.retryable});
}
