import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Tiny HttpClientAdapter that synchronously serves the value returned by
/// [handler]. Used across source unit tests so we don't need `http_mock_adapter`
/// as a dev dep just for a handful of canned responses.
///
/// Return shapes:
///   - `Map` / `List` / anything else  → JSON-encoded with status 200
///   - `String`                        → sent verbatim with status 200
///   - `Exception`                     → thrown (simulates adapter-level error)
///   - `FakeHttpResponse(...)`         → status / body / headers fully controlled
class FakeHttpAdapter implements HttpClientAdapter {
  final Object? Function(RequestOptions) handler;
  final List<RequestOptions> requests = [];

  FakeHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<dynamic>? cancelFuture,
  ) async {
    requests.add(options);
    final raw = handler(options);
    if (raw is Exception) throw raw;
    if (raw is FakeHttpResponse) {
      final body = raw.body;
      final text = body is String ? body : jsonEncode(body);
      return ResponseBody.fromBytes(
        utf8.encode(text),
        raw.statusCode,
        headers: raw.headers ??
            {
              'content-type': ['application/json; charset=utf-8'],
            },
      );
    }
    final encoded = raw is String ? raw : jsonEncode(raw);
    return ResponseBody.fromBytes(
      utf8.encode(encoded),
      200,
      headers: {
        'content-type': ['application/json; charset=utf-8'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class FakeHttpResponse {
  final int statusCode;
  final Object? body;
  final Map<String, List<String>>? headers;
  const FakeHttpResponse({
    required this.statusCode,
    required this.body,
    this.headers,
  });
}

/// Build a [Dio] that routes every request through [handler].
Dio fakeDio(Object? Function(RequestOptions) handler) {
  final dio = Dio();
  dio.httpClientAdapter = FakeHttpAdapter(handler);
  return dio;
}
