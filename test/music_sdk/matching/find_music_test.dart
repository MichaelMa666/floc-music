import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/matching/find_music.dart';
import 'package:floc_music/music_sdk/types.dart';

MusicInfo _info({
  required MusicSource source,
  required String songId,
  required String name,
  required String singer,
  String album = '',
  Duration? interval,
}) => MusicInfo(
      id: MusicInfo.buildId(source, songId),
      name: name,
      singer: singer,
      source: source,
      interval: interval,
      meta: MusicInfoMetaOnline(songId: songId, albumName: album),
    );

SearchResult _bucket(MusicSource source, List<MusicInfo> list) => SearchResult(
      source: source,
      list: list,
      page: 1,
      limit: list.length,
      total: list.length,
      allPage: 1,
    );

void main() {
  group('findMusicMatches (round-1: exact song name + singer includes)', () {
    test('picks exact name match from each other source', () {
      final target = _info(
        source: MusicSource.kg,
        songId: 't',
        name: '晴天',
        singer: '周杰伦',
        interval: const Duration(seconds: 269),
      );
      final others = [
        _bucket(MusicSource.wy, [
          _info(
            source: MusicSource.wy,
            songId: 'wy1',
            name: '晴天',
            singer: '周杰伦',
            interval: const Duration(seconds: 270),
          ),
          _info(
            source: MusicSource.wy,
            songId: 'wy2',
            name: '晴天 (Live)',
            singer: '周杰伦',
            interval: const Duration(seconds: 300),
          ),
        ]),
        _bucket(MusicSource.tx, [
          _info(
            source: MusicSource.tx,
            songId: 'tx1',
            name: '晴天',
            singer: '周杰伦',
            interval: const Duration(seconds: 269),
          ),
        ]),
      ];
      final matches = findMusicMatches(target, others);
      // Both clear round 1; tier 1 (exact interval) extracts tx first,
      // wy comes out in tier 2/3 since its interval is off by 1s.
      expect(matches.map((m) => m.id), ['tx_tx1', 'wy_wy1']);
    });
  });

  group('interval filter (±5s)', () {
    test('drops candidates > 5s off target', () {
      final target = _info(
        source: MusicSource.kg,
        songId: 't',
        name: 'Hello',
        singer: 'Adele',
        interval: const Duration(seconds: 295),
      );
      final others = [
        _bucket(MusicSource.wy, [
          _info(
            source: MusicSource.wy,
            songId: 'off',
            name: 'Hello',
            singer: 'Adele',
            interval: const Duration(seconds: 310), // 15s off, dropped
          ),
          _info(
            source: MusicSource.wy,
            songId: 'close',
            name: 'Hello',
            singer: 'Adele',
            interval: const Duration(seconds: 298),
          ),
        ]),
      ];
      final matches = findMusicMatches(target, others);
      expect(matches.map((m) => m.id), ['wy_close']);
    });

    test('target interval null → accepts any candidate interval', () {
      final target = _info(
        source: MusicSource.kg,
        songId: 't',
        name: '歌名',
        singer: '甲',
      );
      final others = [
        _bucket(MusicSource.wy, [
          _info(
            source: MusicSource.wy,
            songId: 'w1',
            name: '歌名',
            singer: '甲',
            interval: const Duration(seconds: 400),
          ),
        ]),
      ];
      expect(findMusicMatches(target, others), hasLength(1));
    });
  });

  group('sort tiers', () {
    test('exact-interval hits (tier 1) sort before interval-approximate', () {
      final target = _info(
        source: MusicSource.kg,
        songId: 't',
        name: '晴天',
        singer: '周杰伦',
        interval: const Duration(seconds: 269),
      );
      final others = [
        _bucket(MusicSource.wy, [
          _info(
            source: MusicSource.wy,
            songId: 'approx',
            name: '晴天',
            singer: '周杰伦',
            interval: const Duration(seconds: 271), // passes filter but ≠ exact
          ),
        ]),
        _bucket(MusicSource.tx, [
          _info(
            source: MusicSource.tx,
            songId: 'exact',
            name: '晴天',
            singer: '周杰伦',
            interval: const Duration(seconds: 269), // exact match
          ),
        ]),
      ];
      final matches = findMusicMatches(target, others);
      expect(matches.first.id, 'tx_exact');
      expect(matches.map((m) => m.id), ['tx_exact', 'wy_approx']);
    });
  });

  group('round-2 (singer exact + name includes)', () {
    test('matches when candidate name is a superset of target', () {
      final target = _info(
        source: MusicSource.kg,
        songId: 't',
        name: '晴天',
        singer: '周杰伦',
        interval: const Duration(seconds: 269),
      );
      final others = [
        _bucket(MusicSource.wy, [
          _info(
            source: MusicSource.wy,
            songId: 'longer',
            name: '晴天 (Live 2005)',
            singer: '周杰伦',
            interval: const Duration(seconds: 272),
          ),
        ]),
      ];
      final matches = findMusicMatches(target, others);
      expect(matches, hasLength(1));
      expect(matches.first.id, 'wy_longer');
    });
  });

  group('round-3 (album equal + singer includes + name includes)', () {
    test('matches via album when name/singer only partially overlap', () {
      final target = _info(
        source: MusicSource.kg,
        songId: 't',
        name: '稻香',
        singer: '周杰伦',
        album: '魔杰座',
        interval: const Duration(seconds: 223),
      );
      final others = [
        _bucket(MusicSource.wy, [
          _info(
            source: MusicSource.wy,
            songId: 'album-hit',
            name: '稻 香 (remaster)',
            singer: '周杰伦 JC',
            album: '魔杰座',
            interval: const Duration(seconds: 225),
          ),
        ]),
      ];
      final matches = findMusicMatches(target, others);
      expect(matches, hasLength(1));
      expect(matches.first.id, 'wy_album-hit');
    });
  });

  test('singer order insensitive via sortSingers normalization', () {
    final target = _info(
      source: MusicSource.kg,
      songId: 't',
      name: 'Song',
      singer: '周杰伦、陶喆',
      interval: const Duration(seconds: 200),
    );
    final others = [
      _bucket(MusicSource.wy, [
        _info(
          source: MusicSource.wy,
          songId: 'reorder',
          name: 'Song',
          singer: '陶喆&周杰伦',
          interval: const Duration(seconds: 200),
        ),
      ]),
    ];
    final matches = findMusicMatches(target, others);
    expect(matches.map((m) => m.id), ['wy_reorder']);
  });

  test('empty others → empty result (no crash)', () {
    final target = _info(
      source: MusicSource.kg,
      songId: 't',
      name: 'x',
      singer: 'y',
    );
    expect(findMusicMatches(target, const []), isEmpty);
  });

  test('at most one winner per source (round-1 short-circuit)', () {
    final target = _info(
      source: MusicSource.kg,
      songId: 't',
      name: '晴天',
      singer: '周杰伦',
      interval: const Duration(seconds: 269),
    );
    final others = [
      _bucket(MusicSource.wy, [
        _info(
          source: MusicSource.wy,
          songId: 'w1',
          name: '晴天',
          singer: '周杰伦',
          interval: const Duration(seconds: 269),
        ),
        _info(
          source: MusicSource.wy,
          songId: 'w2',
          name: '晴天',
          singer: '周杰伦',
          interval: const Duration(seconds: 270),
        ),
      ]),
    ];
    final matches = findMusicMatches(target, others);
    expect(matches, hasLength(1));
    expect(matches.first.id, 'wy_w1');
  });
}
