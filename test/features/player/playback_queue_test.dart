import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/features/player/playback_queue.dart';
import 'package:floc_music/music_sdk/types.dart';

MusicInfo _song(String id) => MusicInfo(
  id: MusicInfo.buildId(MusicSource.kg, id),
  name: 'song-$id',
  singer: 'x',
  source: MusicSource.kg,
  interval: const Duration(seconds: 200),
  meta: MusicInfoMetaKg(songId: id, albumName: '', hash: 'hash-$id'),
);

void main() {
  group('factory invariants', () {
    test('search queue always single-item + singleLoop', () {
      final q = PlaybackQueue.search(_song('a'));
      expect(q.source, QueueSource.search);
      expect(q.items.length, 1);
      expect(q.mode, PlaybackMode.singleLoop);
    });

    test('playlist rejects empty list', () {
      expect(() => PlaybackQueue.playlist([]), throwsArgumentError);
    });

    test('recent rejects empty list', () {
      expect(() => PlaybackQueue.recent([]), throwsArgumentError);
    });

    test('startIndex clamps into range', () {
      final q = PlaybackQueue.playlist([_song('a'), _song('b')], startIndex: 99);
      expect(q.currentIndex, 1);
      final q2 = PlaybackQueue.playlist([_song('a'), _song('b')], startIndex: -5);
      expect(q2.currentIndex, 0);
    });

    test('playlist keeps provided mode', () {
      final q = PlaybackQueue.playlist(
        [_song('a'), _song('b')],
        mode: PlaybackMode.random,
      );
      expect(q.mode, PlaybackMode.random);
    });
  });

  group('canGoNext / canGoPrev / allowsModeSwitch', () {
    test('search disables both and hides mode switch', () {
      final q = PlaybackQueue.search(_song('a'));
      expect(q.canGoNext, isFalse);
      expect(q.canGoPrev, isFalse);
      expect(q.allowsModeSwitch, isFalse);
    });

    test('playlist with 1 item disables next/prev but allows mode switch', () {
      final q = PlaybackQueue.playlist([_song('a')]);
      expect(q.canGoNext, isFalse);
      expect(q.canGoPrev, isFalse);
      expect(q.allowsModeSwitch, isTrue);
    });

    test('playlist with 2+ items enables both', () {
      final q = PlaybackQueue.playlist([_song('a'), _song('b')]);
      expect(q.canGoNext, isTrue);
      expect(q.canGoPrev, isTrue);
      expect(q.allowsModeSwitch, isTrue);
    });
  });

  group('advance (auto, at end of track)', () {
    final list = [_song('a'), _song('b'), _song('c')];

    test('sequential wraps at end', () {
      var q = PlaybackQueue.playlist(list, mode: PlaybackMode.sequential);
      q = q.advance();
      expect(q.current.id, 'kg_b');
      q = q.advance();
      expect(q.current.id, 'kg_c');
      q = q.advance();
      expect(q.current.id, 'kg_a');
    });

    test('singleLoop stays on the same track', () {
      final q = PlaybackQueue.playlist(list, mode: PlaybackMode.singleLoop);
      final next = q.advance();
      expect(next, same(q));
    });

    test('random picks a different index', () {
      final q = PlaybackQueue.playlist(list, mode: PlaybackMode.random);
      for (var seed = 0; seed < 10; seed++) {
        final n = q.advance(random: Random(seed));
        expect(n.currentIndex, isNot(q.currentIndex));
        expect(n.currentIndex, inInclusiveRange(0, list.length - 1));
      }
    });

    test('single-item queue advance is no-op even in sequential', () {
      final q = PlaybackQueue.playlist([_song('only')], mode: PlaybackMode.sequential);
      expect(q.advance(), same(q));
    });

    test('search queue advance is no-op', () {
      final q = PlaybackQueue.search(_song('x'));
      expect(q.advance(), same(q));
    });
  });

  group('next / prev (user button)', () {
    final list = [_song('a'), _song('b'), _song('c')];

    test('next wraps; prev wraps', () {
      var q = PlaybackQueue.playlist(list);
      q = q.next();
      expect(q.current.id, 'kg_b');
      q = q.next();
      expect(q.current.id, 'kg_c');
      q = q.next();
      expect(q.current.id, 'kg_a'); // wrap
      q = q.prev();
      expect(q.current.id, 'kg_c'); // wrap
    });

    test('singleLoop mode: user-next still advances sequentially', () {
      final q = PlaybackQueue.playlist(list, mode: PlaybackMode.singleLoop);
      expect(q.next().current.id, 'kg_b');
    });

    test('random mode: user-next picks non-current', () {
      final q = PlaybackQueue.playlist(list, mode: PlaybackMode.random);
      for (var seed = 0; seed < 10; seed++) {
        expect(q.next(random: Random(seed)).currentIndex, isNot(0));
      }
    });

    test('search queue next/prev are no-op', () {
      final q = PlaybackQueue.search(_song('x'));
      expect(q.next(), same(q));
      expect(q.prev(), same(q));
    });
  });

  group('withMode', () {
    test('search queue ignores mode changes', () {
      final q = PlaybackQueue.search(_song('x'));
      expect(q.withMode(PlaybackMode.random), same(q));
    });

    test('playlist switches modes', () {
      final q = PlaybackQueue.playlist(
        [_song('a'), _song('b')],
        mode: PlaybackMode.sequential,
      );
      final shuffled = q.withMode(PlaybackMode.random);
      expect(shuffled.mode, PlaybackMode.random);
      // Does not mutate the original.
      expect(q.mode, PlaybackMode.sequential);
    });

    test('same mode returns the same instance', () {
      final q = PlaybackQueue.playlist([_song('a')], mode: PlaybackMode.sequential);
      expect(q.withMode(PlaybackMode.sequential), same(q));
    });
  });

  group('jumpTo', () {
    test('updates currentIndex', () {
      final q = PlaybackQueue.playlist([_song('a'), _song('b'), _song('c')]);
      expect(q.jumpTo(2).currentIndex, 2);
    });

    test('rejects out-of-range', () {
      final q = PlaybackQueue.playlist([_song('a')]);
      expect(() => q.jumpTo(99), throwsRangeError);
      expect(() => q.jumpTo(-1), throwsRangeError);
    });
  });

  group('PlaybackModeX', () {
    test('code round-trips', () {
      for (final m in PlaybackMode.values) {
        expect(PlaybackModeX.fromCode(m.code), m);
      }
    });

    test('fromCode returns null for garbage', () {
      expect(PlaybackModeX.fromCode('nope'), isNull);
    });
  });

  group('immutability', () {
    test('items list is unmodifiable', () {
      final q = PlaybackQueue.playlist([_song('a'), _song('b')]);
      expect(() => q.items.add(_song('c')), throwsUnsupportedError);
    });
  });
}
