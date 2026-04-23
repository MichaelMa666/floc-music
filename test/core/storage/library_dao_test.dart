import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/core/storage/database.dart';
import 'package:floc_music/music_sdk/types.dart';

MusicInfo _song(String id, {MusicSource source = MusicSource.kg}) => MusicInfo(
  id: MusicInfo.buildId(source, id),
  name: 'n-$id',
  singer: 's-$id',
  source: source,
  interval: const Duration(seconds: 120),
  meta: source == MusicSource.kg
      ? MusicInfoMetaKg(songId: id, albumName: 'alb', hash: 'h-$id')
      : MusicInfoMetaOnline(songId: id, albumName: 'alb'),
);

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  group('RecentPlayedDao', () {
    test('record inserts and listRecent returns newest-first', () async {
      final dao = db.recentPlayedDao;
      final t0 = DateTime(2026, 4, 22, 10, 0);
      await dao.record(_song('a'), now: t0);
      await dao.record(_song('b'), now: t0.add(const Duration(seconds: 1)));
      await dao.record(_song('c'), now: t0.add(const Duration(seconds: 2)));
      final entries = await dao.listRecent();
      expect(entries.map((e) => e.info.id), ['kg_c', 'kg_b', 'kg_a']);
    });

    test('re-playing an existing song bumps it to top, no new row', () async {
      final dao = db.recentPlayedDao;
      final t0 = DateTime(2026, 4, 22, 10, 0);
      await dao.record(_song('a'), now: t0);
      await dao.record(_song('b'), now: t0.add(const Duration(seconds: 1)));
      await dao.record(_song('a'), now: t0.add(const Duration(seconds: 2)));
      final entries = await dao.listRecent();
      expect(entries.map((e) => e.info.id), ['kg_a', 'kg_b']);
    });

    test('trims to 100 entries oldest-out', () async {
      final dao = db.recentPlayedDao;
      final t0 = DateTime(2026, 4, 22);
      for (var i = 0; i < 120; i++) {
        await dao.record(_song('s$i'), now: t0.add(Duration(seconds: i)));
      }
      final entries = await dao.listRecent();
      expect(entries, hasLength(100));
      expect(entries.first.info.id, 'kg_s119');
      expect(entries.last.info.id, 'kg_s20');
    });

    test('remove deletes by songKey', () async {
      final dao = db.recentPlayedDao;
      await dao.record(_song('a'));
      await dao.record(_song('b'));
      expect(await dao.remove('kg_a'), 1);
      final entries = await dao.listRecent();
      expect(entries.map((e) => e.info.id), ['kg_b']);
    });

    test('watchRecent emits on record/delete', () async {
      final dao = db.recentPlayedDao;
      final emissions = <List<String>>[];
      final sub = dao
          .watchRecent()
          .listen((list) => emissions.add([for (final e in list) e.info.id]));
      await pumpEventQueue(times: 2);
      await dao.record(_song('a'));
      await pumpEventQueue(times: 2);
      await dao.record(_song('b'));
      await pumpEventQueue(times: 2);
      await sub.cancel();
      expect(emissions.length, greaterThanOrEqualTo(3));
      expect(emissions.first, isEmpty);
      expect(emissions.last.toSet(), {'kg_a', 'kg_b'});
    });

    test('round-trips full MusicInfo (kg hash preserved)', () async {
      final dao = db.recentPlayedDao;
      await dao.record(_song('x'));
      final entry = (await dao.listRecent()).single;
      final meta = entry.info.meta as MusicInfoMetaKg;
      expect(meta.hash, 'h-x');
      expect(meta.albumName, 'alb');
    });
  });

  group('PlaylistDao', () {
    test('create / rename / delete cycle', () async {
      final dao = db.playlistDao;
      final created = await dao.create('喜爱', now: DateTime(2026));
      expect(created.name, '喜爱');

      await dao.rename(created.id, '新的名字');
      final reloaded = await dao.findById(created.id);
      expect(reloaded?.name, '新的名字');

      expect(await dao.delete_(created.id), 1);
      expect(await dao.findById(created.id), isNull);
    });

    test('adding same song twice is idempotent (unique composite)', () async {
      final dao = db.playlistDao;
      final list = await dao.create('A');
      await dao.addSong(list.id, _song('one'));
      await dao.addSong(list.id, _song('one'));
      final songs = await dao.listSongs(list.id);
      expect(songs, hasLength(1));
    });

    test('removeSong deletes the row', () async {
      final dao = db.playlistDao;
      final list = await dao.create('A');
      await dao.addSong(list.id, _song('x'));
      await dao.addSong(list.id, _song('y'));
      expect(await dao.removeSong(list.id, 'kg_x'), 1);
      final songs = await dao.listSongs(list.id);
      expect(songs.map((e) => e.info.id), ['kg_y']);
    });

    test('cascade: deleting a playlist removes its songs', () async {
      final dao = db.playlistDao;
      final list = await dao.create('A');
      await dao.addSong(list.id, _song('x'));
      await dao.delete_(list.id);
      expect(await dao.listSongs(list.id), isEmpty);
    });

    test('playlistsContaining returns the ids membership lives in', () async {
      final dao = db.playlistDao;
      final a = await dao.create('A');
      final b = await dao.create('B');
      final c = await dao.create('C');
      await dao.addSong(a.id, _song('x'));
      await dao.addSong(c.id, _song('x'));
      await dao.addSong(b.id, _song('y'));
      final containing = await dao.playlistsContaining('kg_x');
      expect(containing, {a.id, c.id});
    });

    test('watchSongs emits after mutations', () async {
      final dao = db.playlistDao;
      final list = await dao.create('A');
      final emissions = <List<String>>[];
      final sub = dao
          .watchSongs(list.id)
          .listen((rows) => emissions.add([for (final e in rows) e.info.id]));
      await pumpEventQueue(times: 2);
      await dao.addSong(list.id, _song('x'));
      await pumpEventQueue(times: 2);
      await dao.addSong(list.id, _song('y'));
      await pumpEventQueue(times: 2);
      await dao.removeSong(list.id, 'kg_x');
      await pumpEventQueue(times: 2);
      await sub.cancel();
      expect(emissions.first, isEmpty);
      expect(emissions.last, ['kg_y']);
    });
  });
}
