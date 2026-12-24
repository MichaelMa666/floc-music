import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import 'audio_book_player.dart';
import 'audio_cache_manager.dart';
import 'audiobook_models.dart';
import 'audiobook_source.dart';
import 'ting39/ting39_source.dart';
import 'ting55/ting55_source.dart';

/// Singletons, injected at bootstrap via `ProviderScope(overrides:)`.
final ting39SourceProvider = Provider<Ting39Source>(
  (ref) => throw UnimplementedError('ting39SourceProvider must be overridden'),
);

final ting55SourceProvider = Provider<Ting55Source>(
  (ref) => throw UnimplementedError('ting55SourceProvider must be overridden'),
);

/// Registry of every audiobook source; search aggregates across [all] and the
/// player/detail page route by [AudioBook.source].
final audiobookSourcesProvider = Provider<AudiobookSources>(
  (ref) =>
      throw UnimplementedError('audiobookSourcesProvider must be overridden'),
);

final audioBookPlayerProvider = Provider<AudioBookPlayer>(
  (ref) =>
      throw UnimplementedError('audioBookPlayerProvider must be overridden'),
);

final audioBookmarkDaoProvider = Provider<AudioBookmarkDao>(
  (ref) =>
      throw UnimplementedError('audioBookmarkDaoProvider must be overridden'),
);

final audioResumeDaoProvider = Provider<AudioResumeDao>(
  (ref) =>
      throw UnimplementedError('audioResumeDaoProvider must be overridden'),
);

final audioEpisodeCacheDaoProvider = Provider<AudioEpisodeCacheDao>(
  (ref) => throw UnimplementedError(
    'audioEpisodeCacheDaoProvider must be overridden',
  ),
);

final audioCacheManagerProvider = Provider<AudioCacheManager>(
  (ref) =>
      throw UnimplementedError('audioCacheManagerProvider must be overridden'),
);

// ---- Reactive views ---------------------------------------------------------

/// 有声收藏 list, most-recently-played first.
final savedAudioBooksProvider = StreamProvider<List<AudioBookmarkEntry>>((ref) {
  return ref.watch(audioBookmarkDaoProvider).watchAll();
});

final audioResumeProvider = StreamProvider<AudioResumeEntry?>((ref) {
  return ref.watch(audioResumeDaoProvider).watchLatest();
});

final audioBookCacheProvider =
    StreamProvider.family<List<AudioEpisodeCacheEntry>, String>((ref, bookKey) {
      return ref.watch(audioEpisodeCacheDaoProvider).watchBook(bookKey);
    });

/// Is this book (by [AudioBook.key]) being downloaded right now?
final audioBookCachingProvider = Provider.autoDispose.family<bool, String>((
  ref,
  bookKey,
) {
  final active = ref.watch(audioCacheManagerProvider).activeBooks;
  void onChange() => ref.invalidateSelf();
  active.addListener(onChange);
  ref.onDispose(() => active.removeListener(onChange));
  return active.value.contains(bookKey);
});

/// Is a given book (by [AudioBook.key]) in 收藏?
final isAudioBookSavedProvider = StreamProvider.family<bool, String>((
  ref,
  key,
) {
  return ref.watch(audioBookmarkDaoProvider).watchIsSaved(key);
});

/// Aggregated audiobook search: every source is queried concurrently and the
/// results interleaved round-robin so each site is represented near the top.
/// A single failing source is tolerated (its results are just missing); only
/// when *every* source fails is the error surfaced.
final audioSearchProvider = FutureProvider.family<List<AudioBook>, String>((
  ref,
  keyword,
) async {
  final kw = keyword.trim();
  if (kw.isEmpty) return const [];
  final sources = ref
      .watch(audiobookSourcesProvider)
      .all
      .where((s) => s.includeInSearch);
  final settled = await Future.wait([
    for (final s in sources)
      s
          .search(kw)
          .then<(List<AudioBook>, Object?)>(
            (r) => (r, null),
            onError: (Object e, _) => (const <AudioBook>[], e),
          ),
  ]);
  final merged = _interleave([for (final (r, _) in settled) r]);
  if (merged.isEmpty) {
    // Every source came back empty. If any of them errored (rather than
    // genuinely finding nothing), surface that instead of "no results".
    for (final (_, error) in settled) {
      if (error != null) throw error;
    }
  }
  return merged;
});

/// Round-robin merge: first item of each list, then second of each, … so no
/// single source dominates the head of the list.
List<AudioBook> _interleave(List<List<AudioBook>> lists) {
  final out = <AudioBook>[];
  for (var i = 0; ; i++) {
    var added = false;
    for (final l in lists) {
      if (i < l.length) {
        out.add(l[i]);
        added = true;
      }
    }
    if (!added) break;
  }
  return out;
}

// ---- Player streams ---------------------------------------------------------

final audioNowPlayingProvider = StreamProvider<AudioBookNowPlaying?>((ref) {
  final player = ref.watch(audioBookPlayerProvider);
  return Stream<AudioBookNowPlaying?>.value(
    player.nowPlaying,
  ).followedByStream(player.nowPlayingStream);
});

/// just_audio's raw `positionStream` ticks ~5×/sec; the progress bar only needs
/// whole-second precision. Truncating to seconds + `distinct()` collapses it to
/// ~1 emit/sec, cutting foreground progress-bar rebuilds (and the heat that
/// comes with them) ~5× while the player page is open.
final audioPositionProvider = StreamProvider<Duration>((ref) {
  return ref
      .watch(audioBookPlayerProvider)
      .positionStream
      .map((d) => Duration(seconds: d.inSeconds))
      .distinct();
});

final audioDurationProvider = StreamProvider<Duration?>((ref) {
  return ref.watch(audioBookPlayerProvider).durationStream;
});

final audioPlayingProvider = StreamProvider<bool>((ref) {
  return ref.watch(audioBookPlayerProvider).playingStream;
});

/// Remaining time on the 定时关闭 sleep timer; null when no timer is set.
final audioSleepRemainingProvider = StreamProvider<Duration?>((ref) {
  final player = ref.watch(audioBookPlayerProvider);
  return Stream<Duration?>.value(
    player.sleepRemaining,
  ).followedByStream(player.sleepRemainingStream);
});

extension<T> on Stream<T> {
  Stream<T> followedByStream(Stream<T> next) async* {
    yield* this;
    yield* next;
  }
}
