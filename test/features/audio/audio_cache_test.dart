import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:floc_music/core/storage/database.dart';
import 'package:floc_music/features/audio/audio_cache_manager.dart';
import 'package:floc_music/features/audio/audiobook_models.dart';
import 'package:floc_music/features/audio/audiobook_source.dart';
import 'package:floc_music/features/audio/chunked_download.dart';
import 'package:flutter_test/flutter_test.dart';

/// Serves [content] by Range like a CDN; [onRequest] can fail or alter a call.
class _Cdn implements HttpClientAdapter {
  _Cdn(this.content, {this.onRequest});
  final Uint8List content;
  final ResponseBody? Function(int call, int start, int end)? onRequest;
  final ranges = <String>[];
  final headers = <Map<String, dynamic>>[];

  @override
  Future<ResponseBody> fetch(RequestOptions o, _, _) async {
    final range = o.headers['Range'] as String;
    ranges.add(range);
    headers.add(o.headers);
    final m = RegExp(r'bytes=(\d+)-(\d+)').firstMatch(range)!;
    final start = int.parse(m[1]!);
    final end = int.parse(m[2]!).clamp(0, content.length - 1);
    return onRequest?.call(ranges.length, start, end) ??
        partial(content.sublist(start, end + 1), start, end);
  }

  ResponseBody partial(List<int> bytes, int start, int end) =>
      ResponseBody.fromBytes(
        bytes,
        206,
        headers: {
          'content-range': ['bytes $start-$end/${content.length}'],
        },
      );

  @override
  void close({bool force = false}) {}
}

class _Source extends AudiobookSource {
  @override
  String get sourceId => 'fake';
  @override
  int get episodesPerPage => 100;
  @override
  Map<String, String> get downloadHeaders => const {'Referer': 'https://ref/'};
  @override
  Future<List<AudioBook>> search(String keyword) async => const [];
  @override
  Future<AudioBook> bookDetail(String bookId) => throw UnimplementedError();
  @override
  Future<List<AudioEpisode>> episodePage(AudioBook book, int page) async =>
      const [];
  @override
  Future<String> resolveAudioUrl(String bookId, String cid) async =>
      'https://cdn/$cid.m4s';
}

void main() {
  final content = Uint8List.fromList(List.generate(1000, (i) => i % 251));
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('audio_cache_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<Uint8List> fetch(_Cdn cdn, {CancelToken? cancel}) async {
    final path = '${dir.path}/out';
    await downloadInChunks(
      Dio()..httpClientAdapter = cdn,
      'https://cdn/a',
      path,
      chunkBytes: 400,
      retryDelay: Duration.zero,
      cancelToken: cancel,
    );
    return File(path).readAsBytes();
  }

  test('downloads in consecutive ranges', () async {
    final cdn = _Cdn(content);
    expect(await fetch(cdn), content);
    expect(cdn.ranges, ['bytes=0-399', 'bytes=400-799', 'bytes=800-1199']);
  });

  test('a dropped chunk resumes from the bytes already received', () async {
    late final _Cdn cdn;
    cdn = _Cdn(
      content,
      onRequest: (call, start, end) => switch (call) {
        // Connection cut 100 bytes into the second chunk, then a 503.
        2 => ResponseBody(
          () async* {
            yield content.sublist(400, 500);
            throw const SocketException('reset');
          }(),
          206,
          headers: {
            'content-range': ['bytes 400-799/1000'],
          },
        ),
        3 => ResponseBody.fromString('busy', 503),
        _ => null,
      },
    );
    expect(await fetch(cdn), content);
    expect(cdn.ranges.sublist(1, 4), [
      'bytes=400-799',
      'bytes=500-899',
      'bytes=500-899',
    ]);
  });

  test('accepts a server that ignores Range', () async {
    final cdn = _Cdn(
      content,
      onRequest: (_, _, _) => ResponseBody.fromBytes(content, 200),
    );
    expect(await fetch(cdn), content);
    expect(cdn.ranges, hasLength(1));
  });

  test('gives up after repeated failures', () async {
    final cdn = _Cdn(
      content,
      onRequest: (_, _, _) => ResponseBody.fromString('no', 403),
    );
    await expectLater(fetch(cdn), throwsA(isA<HttpException>()));
    expect(cdn.ranges, hasLength(3));
  });

  group('AudioCacheManager', () {
    const book = AudioBook(id: '1', name: 'b', source: 'fake');
    const episodes = [
      AudioEpisode(cid: 'e0', title: '0', index: 0),
      AudioEpisode(cid: 'e1', title: '1', index: 1),
    ];
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    AudioCacheManager manager(_Cdn cdn) => AudioCacheManager(
      dio: Dio()..httpClientAdapter = cdn,
      sources: AudiobookSources([_Source()]),
      dao: db.audioEpisodeCacheDao,
      cacheDir: dir,
    );

    test('stores the episode using the source headers', () async {
      final cdn = _Cdn(content);
      final cache = manager(cdn);
      expect(await cache.cacheEpisode(book, episodes[0]), isTrue);
      final path = await cache.localPath(book, episodes[0]);
      expect(await File(path!).readAsBytes(), content);
      expect(cdn.headers.single['Referer'], 'https://ref/');
      expect(cache.activeBooks.value, isEmpty);
    });

    test('cancel stops the run and leaves no half-finished row', () async {
      late final AudioCacheManager cache;
      final cdn = _Cdn(
        content,
        onRequest: (_, _, _) {
          expect(cache.activeBooks.value, {book.key});
          cache.cancel(book.key);
          return null;
        },
      );
      cache = manager(cdn);
      final count = await cache.cacheNext(
        book,
        startIndex: 0,
        totalEpisodes: 2,
        known: episodes,
      );
      expect(count, 0);
      expect(cdn.ranges, hasLength(1));
      expect(cache.activeBooks.value, isEmpty);
      expect(await db.audioEpisodeCacheDao.find(book.key, 'e0'), isNull);
      expect(dir.listSync(), isEmpty);
    });

    test('interrupted rows become retryable on the next launch', () async {
      final dao = db.audioEpisodeCacheDao;
      await dao.enqueue(book, episodes[0]);
      await dao.failInterrupted();
      expect((await dao.find(book.key, 'e0'))!.status, AudioCacheStatus.failed);
    });
  });
}
