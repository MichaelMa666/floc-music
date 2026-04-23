import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/core/storage/database.dart';
import 'package:floc_music/features/download/local_first_resolver.dart';
import 'package:floc_music/features/player/play_url_resolver.dart';
import 'package:floc_music/music_sdk/api_source.dart';
import 'package:floc_music/music_sdk/types.dart';

class _RecordingResolver implements PlayUrlResolver {
  int calls = 0;
  final String url;
  _RecordingResolver({required this.url});

  @override
  Future<ResolvedUrl> resolve(
    MusicInfo song,
    Quality quality, {
    CancelToken? cancel,
  }) async {
    calls++;
    return ResolvedUrl(
      info: song,
      url: MusicUrlInfo(id: song.id, url: url, quality: quality),
    );
  }
}

MusicInfo _song() => MusicInfo(
  id: 'wy_s',
  name: 'n',
  singer: 's',
  source: MusicSource.wy,
  interval: const Duration(seconds: 180),
  meta: const MusicInfoMetaOnline(songId: 's', albumName: ''),
);

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('no download row → delegate is called, returns its result', () async {
    final delegate = _RecordingResolver(url: 'https://cdn/x.mp3');
    final r = LocalFirstResolver(delegate: delegate, dao: db.downloadDao);
    final resolved = await r.resolve(_song(), Quality.q320k);
    expect(resolved.url.url, 'https://cdn/x.mp3');
    expect(delegate.calls, 1);
  });

  test('done + file exists → returns file:// URL, delegate NOT called', () async {
    final tmp = await File(
      '${Directory.systemTemp.path}/floc_test_${DateTime.now().microsecondsSinceEpoch}.m4a',
    ).create();
    await tmp.writeAsString('fake audio');
    try {
      await db.downloadDao.enqueue(_song(), Quality.q320k);
      await db.downloadDao.markDone('wy_s', tmp.path, 10);

      final delegate = _RecordingResolver(url: 'https://cdn/x.mp3');
      final r = LocalFirstResolver(delegate: delegate, dao: db.downloadDao);
      final resolved = await r.resolve(_song(), Quality.q320k);
      expect(resolved.url.url, startsWith('file://'));
      expect(delegate.calls, 0);
    } finally {
      await tmp.delete();
    }
  });

  test('done but file missing → fall back to delegate', () async {
    await db.downloadDao.enqueue(_song(), Quality.q320k);
    await db.downloadDao.markDone('wy_s', '/tmp/does/not/exist.m4a', 10);
    final delegate = _RecordingResolver(url: 'https://cdn/x.mp3');
    final r = LocalFirstResolver(delegate: delegate, dao: db.downloadDao);
    final resolved = await r.resolve(_song(), Quality.q320k);
    expect(resolved.url.url, 'https://cdn/x.mp3');
    expect(delegate.calls, 1);
  });

  test('downloading status (not done) → delegate still called', () async {
    await db.downloadDao.enqueue(_song(), Quality.q320k);
    await db.downloadDao.updateProgress('wy_s', 100, 1000);
    final delegate = _RecordingResolver(url: 'https://cdn/x.mp3');
    final r = LocalFirstResolver(delegate: delegate, dao: db.downloadDao);
    await r.resolve(_song(), Quality.q320k);
    expect(delegate.calls, 1);
  });
}
