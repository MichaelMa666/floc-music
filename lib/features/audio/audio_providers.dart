import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import 'audio_book_player.dart';
import 'ting39/ting39_models.dart';
import 'ting39/ting39_source.dart';

/// Singletons, injected at bootstrap via `ProviderScope(overrides:)`.
final ting39SourceProvider = Provider<Ting39Source>(
  (ref) => throw UnimplementedError('ting39SourceProvider must be overridden'),
);

final audioBookPlayerProvider = Provider<AudioBookPlayer>(
  (ref) =>
      throw UnimplementedError('audioBookPlayerProvider must be overridden'),
);

final audioBookmarkDaoProvider = Provider<AudioBookmarkDao>(
  (ref) =>
      throw UnimplementedError('audioBookmarkDaoProvider must be overridden'),
);

// ---- Reactive views ---------------------------------------------------------

/// 有声收藏 list, most-recently-played first.
final savedAudioBooksProvider = StreamProvider<List<AudioBookmarkEntry>>((ref) {
  return ref.watch(audioBookmarkDaoProvider).watchAll();
});

/// Is a given book in 收藏?
final isAudioBookSavedProvider = StreamProvider.family<bool, String>((ref, id) {
  return ref.watch(audioBookmarkDaoProvider).watchIsSaved(id);
});

/// Audiobook search results for a keyword.
final audioSearchProvider =
    FutureProvider.family<List<AudioBook>, String>((ref, keyword) async {
  final kw = keyword.trim();
  if (kw.isEmpty) return const [];
  return ref.watch(ting39SourceProvider).search(kw);
});

// ---- Player streams ---------------------------------------------------------

final audioNowPlayingProvider = StreamProvider<AudioBookNowPlaying?>((ref) {
  final player = ref.watch(audioBookPlayerProvider);
  return Stream<AudioBookNowPlaying?>.value(player.nowPlaying)
      .followedByStream(player.nowPlayingStream);
});

final audioPositionProvider = StreamProvider<Duration>((ref) {
  return ref.watch(audioBookPlayerProvider).positionStream;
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
  return Stream<Duration?>.value(player.sleepRemaining)
      .followedByStream(player.sleepRemainingStream);
});

extension<T> on Stream<T> {
  Stream<T> followedByStream(Stream<T> next) async* {
    yield* this;
    yield* next;
  }
}
