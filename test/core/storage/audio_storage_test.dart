import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/core/storage/database.dart';
import 'package:floc_music/features/audio/audiobook_models.dart';

const _book = AudioBook(
  id: '42',
  name: '测试有声书',
  source: 'ting55',
  author: '演播者',
  totalEpisodes: 100,
);
const _episode = AudioEpisode(cid: 'c7', title: '第 8 集', index: 7);

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('resume is saved even when the book is not in 收藏', () async {
    expect(await db.audioBookmarkDao.findByBookId(_book.key), isNull);

    await db.audioResumeDao.save(
      book: _book,
      totalEpisodes: 100,
      episode: _episode,
      position: const Duration(minutes: 12, seconds: 34),
    );

    final resume = await db.audioResumeDao.latest();
    expect(resume, isNotNull);
    expect(resume!.book.key, 'ting55_42');
    expect(resume.episode.cid, 'c7');
    expect(resume.episode.index, 7);
    expect(resume.position, const Duration(minutes: 12, seconds: 34));
    expect(await db.audioBookmarkDao.findByBookId(_book.key), isNull);
  });

  test('new resume replaces the single previous snapshot', () async {
    await db.audioResumeDao.save(
      book: _book,
      totalEpisodes: 100,
      episode: _episode,
      position: Duration.zero,
    );
    const next = AudioEpisode(cid: 'c8', title: '第 9 集', index: 8);
    await db.audioResumeDao.save(
      book: _book,
      totalEpisodes: 100,
      episode: next,
      position: const Duration(seconds: 9),
    );

    final resume = await db.audioResumeDao.latest();
    expect(resume!.episode.cid, 'c8');
    expect(resume.position, const Duration(seconds: 9));
  });

  test('episode cache persists metadata, progress and local path', () async {
    final dao = db.audioEpisodeCacheDao;
    await dao.enqueue(_book, _episode);
    var row = await dao.find(_book.key, _episode.cid);
    expect(row!.status, AudioCacheStatus.queued);
    expect(row.episode.title, '第 8 集');

    await dao.updateProgress(row.cacheKey, 25, 100);
    row = await dao.find(_book.key, _episode.cid);
    expect(row!.status, AudioCacheStatus.downloading);
    expect(row.bytes, 25);

    await dao.markDone(row.cacheKey, '/tmp/c7.mp3', 100);
    row = await dao.findByIndex(_book.key, 7);
    expect(row!.status, AudioCacheStatus.done);
    expect(row.localPath, '/tmp/c7.mp3');
    expect(await dao.totalBytesCached(), 100);
  });
}
