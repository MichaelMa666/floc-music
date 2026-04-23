import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/core/storage/database.dart';

void main() {
  late AppDatabase db;
  late SearchHistoryDao dao;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dao = db.searchHistoryDao;
  });

  tearDown(() => db.close());

  test('record stores a keyword; listRecent reads it back', () async {
    await dao.record('周杰伦');
    expect(await dao.listRecent(), ['周杰伦']);
  });

  test('record trims whitespace and skips empty', () async {
    await dao.record('  hello  ');
    await dao.record('');
    await dao.record('   ');
    expect(await dao.listRecent(), ['hello']);
  });

  test('same keyword re-search bumps it to the top, no dup row', () async {
    final t0 = DateTime(2026, 4, 22, 10, 0);
    await dao.record('a', now: t0);
    await dao.record('b', now: t0.add(const Duration(seconds: 1)));
    await dao.record('a', now: t0.add(const Duration(seconds: 2))); // re-search

    expect(await dao.listRecent(), ['a', 'b']);
    final rows = await db.select(db.searchHistory).get();
    expect(rows, hasLength(2));
  });

  test('caps the table at SearchHistoryDao.maxEntries (15) oldest-out', () async {
    final base = DateTime(2026, 4, 22, 10, 0);
    for (var i = 0; i < 20; i++) {
      await dao.record('k$i', now: base.add(Duration(seconds: i)));
    }
    final recent = await dao.listRecent();
    expect(recent, hasLength(15));
    // Newest-first, so index 0 is k19, index 14 is k5.
    expect(recent.first, 'k19');
    expect(recent.last, 'k5');
    expect(recent.contains('k0'), isFalse);
    expect(recent.contains('k4'), isFalse);
  });

  test('watchRecent emits on every record/delete', () async {
    final stream = dao.watchRecent();
    final emissions = <List<String>>[];
    final sub = stream.listen(emissions.add);
    await pumpEventQueue(times: 2);

    await dao.record('a', now: DateTime(2026, 4, 22, 10, 0));
    await pumpEventQueue(times: 2);

    await dao.record('b', now: DateTime(2026, 4, 22, 10, 1));
    await pumpEventQueue(times: 2);

    await dao.remove('a');
    await pumpEventQueue(times: 2);

    await sub.cancel();

    // Initial emission (empty) + 3 updates = 4 states minimum.
    expect(emissions.length, greaterThanOrEqualTo(4));
    expect(emissions.first, isEmpty);
    expect(emissions.last, ['b']);
  });

  test('remove deletes by keyword', () async {
    await dao.record('x');
    await dao.record('y');
    final removed = await dao.remove('x');
    expect(removed, 1);
    expect(await dao.listRecent(), ['y']);
  });

  test('clear wipes everything', () async {
    await dao.record('x');
    await dao.record('y');
    final removed = await dao.clear();
    expect(removed, 2);
    expect(await dao.listRecent(), isEmpty);
  });
}
