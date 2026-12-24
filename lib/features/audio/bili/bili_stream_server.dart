import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'bili_client.dart';

/// Loopback server that presents a B站 DASH audio file as an HLS stream.
///
/// The files are fragmented MP4. Handed one directly, iOS's AVPlayer walks
/// every fragment before it starts, i.e. downloads the whole file (tens of MB,
/// and a timeout for hour-long parts). The file's own `sidx` index lists each
/// fragment's size and duration, which is exactly what an HLS byte-range
/// playlist needs, so playback starts at once and fetches only what is heard.
///
/// It also adds the Referer the CDN requires and swaps in a fresh URL when the
/// signed one expires mid-episode.
class BiliStreamServer {
  BiliStreamServer({required Dio dio}) : _dio = dio;

  final Dio _dio;
  final List<HttpServer> _servers = [];
  int _latest = 0;

  static const _playlistPath = '/index.m3u8';
  static const _audioPath = '/audio.m4a';
  static const _indexProbeBytes = 64 * 1024;

  /// Serve the audio behind [resolve] and return the local URL to play.
  ///
  /// Every call binds a new port: iOS can silently kill a listening socket
  /// while the app is suspended, so an old server can't be trusted.
  Future<String> serve(Future<String> Function() resolve) async {
    final id = ++_latest;
    final session = _Session(_dio, resolve, await resolve());
    final playlist = await session.playlist();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    if (id != _latest) {
      await server.close(force: true);
      throw const BiliException('已切换到其他剧集', retryable: false);
    }
    _servers.add(server);
    // The previous server may still feed the outgoing episode; drop older ones.
    while (_servers.length > 2) {
      unawaited(_servers.removeAt(0).close(force: true));
    }
    server.listen((request) => _handle(request, session, playlist));
    final path = playlist == null ? _audioPath : _playlistPath;
    return 'http://127.0.0.1:${server.port}$path';
  }

  Future<void> _handle(
    HttpRequest request,
    _Session session,
    String? playlist,
  ) async {
    final response = request.response;
    try {
      if (request.uri.path == _playlistPath && playlist != null) {
        response.headers.contentType = ContentType(
          'application',
          'vnd.apple.mpegurl',
        );
        response.write(playlist);
      } else if (request.uri.path == _audioPath) {
        await session.pipe(request);
      } else {
        response.statusCode = HttpStatus.notFound;
      }
    } catch (_) {
      // Upstream failed or the player hung up. If headers are already out the
      // broken body tells the player; otherwise report a gateway error.
      try {
        response.statusCode = HttpStatus.badGateway;
      } catch (_) {}
    }
    try {
      await response.close();
    } catch (_) {}
  }

  /// Build an HLS playlist from the head of the file, or null when it has no
  /// usable `sidx`. [needed] receives the byte count required when [head] is
  /// cut off inside the index.
  static String? buildPlaylist(
    Uint8List head, {
    void Function(int needed)? needed,
  }) {
    final data = ByteData.sublistView(head);
    var offset = 0;
    while (offset + 8 <= head.length) {
      final size = data.getUint32(offset);
      final type = String.fromCharCodes(head, offset + 4, offset + 8);
      if (type != 'sidx') {
        if (size < 8 || type == 'moof' || type == 'mdat') return null;
        offset += size;
        continue;
      }
      final end = offset + size;
      if (end > head.length) {
        needed?.call(end);
        return null;
      }
      final version = head[offset + 8];
      final timescale = data.getUint32(offset + 16);
      if (timescale == 0) return null;
      // version 0 stores two 32-bit times/offsets, version 1 two 64-bit ones.
      final firstOffset = version == 0
          ? data.getUint32(offset + 24)
          : data.getUint64(offset + 28);
      final countAt = offset + (version == 0 ? 30 : 38);
      final count = data.getUint16(countAt);
      if (count == 0 || countAt + 2 + count * 12 > end) return null;

      var position = end + firstOffset;
      var longest = 0.0;
      final body = StringBuffer();
      for (var i = 0; i < count; i++) {
        final at = countAt + 2 + i * 12;
        final ref = data.getUint32(at);
        if (ref & 0x80000000 != 0) return null; // nested index
        final seconds = data.getUint32(at + 4) / timescale;
        if (seconds > longest) longest = seconds;
        body
          ..writeln('#EXTINF:${seconds.toStringAsFixed(5)},')
          ..writeln('#EXT-X-BYTERANGE:$ref@$position')
          ..writeln(_audioPath.substring(1));
        position += ref;
      }
      return '#EXTM3U\n'
          '#EXT-X-VERSION:7\n'
          '#EXT-X-TARGETDURATION:${longest.ceil()}\n'
          '#EXT-X-PLAYLIST-TYPE:VOD\n'
          '#EXT-X-MAP:URI="${_audioPath.substring(1)}",'
          'BYTERANGE="$offset@0"\n'
          '$body'
          '#EXT-X-ENDLIST\n';
    }
    return null;
  }
}

/// One episode being streamed: its current CDN URL and how to renew it.
class _Session {
  _Session(this._dio, this._resolve, this._url);

  final Dio _dio;
  final Future<String> Function() _resolve;
  String _url;

  Future<String?> playlist() async {
    var bytes = BiliStreamServer._indexProbeBytes;
    for (var attempt = 0; attempt < 2; attempt++) {
      final resp = await _open('bytes=0-${bytes - 1}');
      final head = BytesBuilder(copy: false);
      await resp.data!.stream.forEach(head.add);
      int? needed;
      final playlist = BiliStreamServer.buildPlaylist(
        head.takeBytes(),
        needed: (n) => needed = n,
      );
      if (needed == null) return playlist;
      bytes = needed!;
    }
    return null;
  }

  Future<void> pipe(HttpRequest request) async {
    final range = request.headers.value(HttpHeaders.rangeHeader);
    final cancel = CancelToken();
    final response = request.response;
    // The player drops connections when seeking; stop the upstream fetch too.
    unawaited(
      response.done.then<void>(
        (_) => cancel.cancel(),
        onError: (_) => cancel.cancel(),
      ),
    );
    // The CDN refuses requests without a Range, so always send one.
    final upstream = await _open(range ?? 'bytes=0-', cancel: cancel);
    final headers = upstream.headers;
    final length = int.tryParse(headers.value('content-length') ?? '');
    final contentRange = headers.value('content-range');
    response.headers
      ..contentType = ContentType('audio', 'mp4')
      ..set(HttpHeaders.acceptRangesHeader, 'bytes');
    if (length != null) response.contentLength = length;
    if (range != null && contentRange != null) {
      response.statusCode = HttpStatus.partialContent;
      response.headers.set(HttpHeaders.contentRangeHeader, contentRange);
    }
    if (request.method == 'HEAD') {
      cancel.cancel();
      return;
    }
    await response.addStream(upstream.data!.stream);
  }

  /// Open [range] upstream, renewing the signed URL once if it is refused.
  Future<Response<ResponseBody>> _open(
    String range, {
    CancelToken? cancel,
  }) async {
    for (var renewed = false; ; renewed = true) {
      final url = _url;
      final resp = await _dio.get<ResponseBody>(
        url,
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.stream,
          validateStatus: (_) => true,
          headers: {
            ...BiliClient.headers,
            'Accept-Encoding': 'identity',
            'Range': range,
          },
        ),
      );
      final status = resp.statusCode ?? 0;
      if (status == 206) return resp;
      if (renewed) {
        throw BiliException('B站音频请求失败（HTTP $status）', statusCode: status);
      }
      // Another request may have renewed it already.
      if (_url == url) _url = await _resolve();
    }
  }
}
