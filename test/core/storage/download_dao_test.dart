import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/core/storage/database.dart';
import 'package:floc_music/music_sdk/types.dart';

MusicInfo _song(String id) => MusicInfo(
  id: MusicInfo.buildId(MusicSource.wy, id),
  name: 'n-$id',
  singer: 's',
  source: MusicSource.wy,
  interval: const Duration(seconds: 180),
  meta: MusicInfoMetaOnline(songId: id, albumName: 'a'),
);

void main() {
  late AppDatabase db;
  late DownloadDao dao;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dao = db.downloadDao;
  });
  tearDown(() => db.close());

  test('enqueue inserts a queued row', () async {
    await dao.enqueue(_song('a'), Quality.q320k);
    final entry = await dao.findBySongKey('wy_a');
    expect(entry, isNotNull);
    expect(entry!.status, DownloadStatus.queued);
    expect(entry.quality, Quality.q320k);
    expect(entry.bytes, 0);
  });

  test('updateProgress sets status=downloading and bytes/total', () async {
    await dao.enqueue(_song('a'), Quality.q320k);
    await dao.updateProgress('wy_a', 512, 1024);
    final entry = await dao.findBySongKey('wy_a');
    expect(entry!.status, DownloadStatus.downloading);
    expect(entry.bytes, 512);
    expect(entry.totalBytes, 1024);
    expect(entry.progress, 0.5);
  });

  test('markDone sets done + clears error', () async {
    await dao.enqueue(_song('a'), Quality.q320k);
    await dao.markFailed('wy_a', 'earlier fail');
    await dao.markDone('wy_a', '/tmp/x.m4a', 1024);
    final entry = await dao.findBySongKey('wy_a');
    expect(entry!.status, DownloadStatus.done);
    expect(entry.localPath, '/tmp/x.m4a');
    expect(entry.totalBytes, 1024);
    expect(entry.errorMessage, isNull);
  });

  test('markFailed sets failed + errorMessage', () async {
    await dao.enqueue(_song('a'), Quality.q320k);
    await dao.markFailed('wy_a', 'boom');
    final entry = await dao.findBySongKey('wy_a');
    expect(entry!.status, DownloadStatus.failed);
    expect(entry.errorMessage, 'boom');
  });

  test('re-enqueue resets an existing row (e.g. retry failed)', () async {
    await dao.enqueue(_song('a'), Quality.q320k);
    await dao.markFailed('wy_a', 'earlier fail');
    await dao.enqueue(_song('a'), Quality.q320k);
    final entry = await dao.findBySongKey('wy_a');
    expect(entry!.status, DownloadStatus.queued);
    expect(entry.errorMessage, isNull);
    expect(entry.bytes, 0);
  });

  test('remove deletes the row', () async {
    await dao.enqueue(_song('a'), Quality.q320k);
    await dao.remove('wy_a');
    expect(await dao.findBySongKey('wy_a'), isNull);
  });

  test('totalBytesCached sums done rows only', () async {
    await dao.enqueue(_song('a'), Quality.q320k);
    await dao.markDone('wy_a', '/tmp/a.m4a', 1000);
    await dao.enqueue(_song('b'), Quality.q320k);
    await dao.markDone('wy_b', '/tmp/b.m4a', 2000);
    await dao.enqueue(_song('c'), Quality.q320k);
    await dao.markFailed('wy_c', 'no');
    expect(await dao.totalBytesCached(), 3000);
  });

  test('listDone filters to completed downloads', () async {
    await dao.enqueue(_song('a'), Quality.q320k);
    await dao.markDone('wy_a', '/tmp/a.m4a', 1000);
    await dao.enqueue(_song('b'), Quality.q320k);
    final done = await dao.listDone();
    expect(done, hasLength(1));
    expect(done.single.info.id, 'wy_a');
  });

  test('watchBySongKey emits the current row on each mutation', () async {
    await dao.enqueue(_song('a'), Quality.q320k);
    final emissions = <DownloadStatus?>[];
    final sub = dao
        .watchBySongKey('wy_a')
        .listen((entry) => emissions.add(entry?.status));
    await pumpEventQueue(times: 2);
    await dao.updateProgress('wy_a', 500, 1000);
    await pumpEventQueue(times: 2);
    await dao.markDone('wy_a', '/tmp/x.m4a', 1000);
    await pumpEventQueue(times: 2);
    await sub.cancel();
    expect(emissions, containsAll([
      DownloadStatus.queued,
      DownloadStatus.downloading,
      DownloadStatus.done,
    ]));
  });
}
