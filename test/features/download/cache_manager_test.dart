import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/core/storage/database.dart';
import 'package:floc_music/features/download/cache_manager.dart';
import 'package:floc_music/music_sdk/types.dart';

MusicInfo _song(String id) => MusicInfo(
  id: 'wy_$id',
  name: 'n',
  singer: 's',
  source: MusicSource.wy,
  interval: const Duration(seconds: 180),
  meta: MusicInfoMetaOnline(songId: id, albumName: ''),
);

void main() {
  late AppDatabase db;
  late Directory dir;
  late CacheManager cache;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    dir = await Directory.systemTemp
        .createTemp('floc_cache_test_${DateTime.now().microsecondsSinceEpoch}_');
    cache = CacheManager(dao: db.downloadDao, downloadsDir: dir);
  });

  tearDown(() async {
    await db.close();
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('totalBytes is 0 on empty DB', () async {
    expect(await cache.totalBytes(), 0);
  });

  test('totalBytes sums completed rows', () async {
    await db.downloadDao.enqueue(_song('a'), Quality.q320k);
    await db.downloadDao.markDone('wy_a', '/tmp/a', 1000);
    await db.downloadDao.enqueue(_song('b'), Quality.q320k);
    await db.downloadDao.markDone('wy_b', '/tmp/b', 2000);
    expect(await cache.totalBytes(), 3000);
  });

  test('clearAll removes files + rows', () async {
    final a = File('${dir.path}/a.m4a')..writeAsStringSync('aaaa');
    await db.downloadDao.enqueue(_song('a'), Quality.q320k);
    await db.downloadDao.markDone('wy_a', a.path, 4);
    await cache.clearAll();
    expect(await a.exists(), isFalse);
    expect(await db.downloadDao.findBySongKey('wy_a'), isNull);
  });

  test('clearOne removes one file + one row', () async {
    final a = File('${dir.path}/a.m4a')..writeAsStringSync('a');
    final b = File('${dir.path}/b.m4a')..writeAsStringSync('b');
    await db.downloadDao.enqueue(_song('a'), Quality.q320k);
    await db.downloadDao.markDone('wy_a', a.path, 1);
    await db.downloadDao.enqueue(_song('b'), Quality.q320k);
    await db.downloadDao.markDone('wy_b', b.path, 1);
    await cache.clearOne('wy_a');
    expect(await a.exists(), isFalse);
    expect(await b.exists(), isTrue);
    expect(await db.downloadDao.findBySongKey('wy_a'), isNull);
    expect(await db.downloadDao.findBySongKey('wy_b'), isNotNull);
  });

  test('exceedsCap respects the configured cap', () async {
    await db.downloadDao.enqueue(_song('a'), Quality.q320k);
    await db.downloadDao.markDone('wy_a', '/tmp/a', 100);
    expect(await cache.exceedsCap(capBytes: 50), isTrue);
    expect(await cache.exceedsCap(capBytes: 200), isFalse);
  });

  test('default 500MB cap constant', () {
    expect(CacheManager.defaultCapBytes, 500 * 1024 * 1024);
  });
}
