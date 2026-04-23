import 'dart:convert';

import 'package:dio/dio.dart';

import '../constants.dart';

/// Single Dio instance shared by every source. Consistent UA + timeouts in
/// one place; interceptors (logging, retry policy) can be added here later.
Dio buildDio() {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'User-Agent': kAppUserAgent},
      validateStatus: (code) => code != null && code >= 200 && code < 500,
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      // Several music APIs (kg/kw/tx/mg) serve JSON with a non-JSON
      // Content-Type (text/plain, text/html). Dio's default transformer
      // leaves those bodies as String, which blows up `resp.data['...']`
      // access downstream. If the request asked for json, try to decode.
      onResponse: (response, handler) {
        final data = response.data;
        final wantsJson =
            response.requestOptions.responseType == ResponseType.json;
        if (wantsJson && data is String && data.isNotEmpty) {
          try {
            response.data = jsonDecode(data);
          } catch (_) {
            // not JSON → leave raw string; source-level parser will error
            // with a clearer message than a cast failure.
          }
        }
        handler.next(response);
      },
    ),
  );
  return dio;
}
