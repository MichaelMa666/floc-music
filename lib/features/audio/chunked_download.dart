import 'dart:io';

import 'package:dio/dio.dart';

/// Download [url] to [path] in consecutive `Range` requests.
///
/// Some CDNs (B站) refuse whole-file requests, and small pieces also mean a
/// dropped connection only repeats the missing bytes: a retry continues from
/// what is already on disk. Servers that ignore `Range` and answer 200 are
/// handled by writing that full body.
///
/// Throws a [DioException] of type `cancel` when [cancelToken] is cancelled.
Future<void> downloadInChunks(
  Dio dio,
  String url,
  String path, {
  Map<String, String> headers = const {},
  int chunkBytes = 4 * 1024 * 1024,
  int maxAttempts = 3,
  Duration retryDelay = const Duration(seconds: 1),
  CancelToken? cancelToken,
  void Function(int received, int total)? onProgress,
}) async {
  final file = await File(path).open(mode: FileMode.write);
  try {
    var offset = 0;
    int? total;
    var failures = 0;
    while (total == null || offset < total) {
      final cancelled = cancelToken?.cancelError;
      if (cancelled != null) throw cancelled;
      final start = offset;
      try {
        final resp = await dio.get<ResponseBody>(
          url,
          cancelToken: cancelToken,
          options: Options(
            responseType: ResponseType.stream,
            validateStatus: (_) => true,
            headers: {
              ...headers,
              'Accept-Encoding': 'identity',
              'Range': 'bytes=$start-${start + chunkBytes - 1}',
            },
          ),
        );
        final status = resp.statusCode ?? 0;
        if (status == 206) {
          final range = _parseContentRange(resp.headers.value('content-range'));
          if (range == null || range.start != start) {
            throw const HttpException('分段响应与请求不符');
          }
          total = range.total;
        } else if (status == 200) {
          // Range ignored: this is the whole file from byte 0.
          offset = 0;
          await file.setPosition(0);
          await file.truncate(0);
          final length = int.tryParse(
            resp.headers.value('content-length') ?? '',
          );
          total = length != null && length > 0 ? length : null;
        } else {
          throw HttpException('下载失败（HTTP $status）');
        }
        await for (final bytes in resp.data!.stream) {
          await file.writeFrom(bytes);
          offset += bytes.length;
          onProgress?.call(offset, total ?? 0);
        }
        if (status == 200) {
          if (total != null && offset < total) {
            throw const HttpException('下载中断');
          }
          return;
        }
        if (offset == start) throw const HttpException('下载中断');
        failures = 0;
      } catch (e) {
        if (e is DioException && e.type == DioExceptionType.cancel) rethrow;
        if (++failures >= maxAttempts) rethrow;
        await Future<void>.delayed(retryDelay * failures);
      }
    }
  } finally {
    await file.close();
  }
}

({int start, int total})? _parseContentRange(String? value) {
  final m = RegExp(r'^bytes (\d+)-\d+/(\d+)$').firstMatch(value?.trim() ?? '');
  if (m == null) return null;
  return (start: int.parse(m[1]!), total: int.parse(m[2]!));
}
