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
  return dio;
}
