import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'audio_handler.dart';
import 'playback_queue.dart';

/// Injected at app bootstrap via `ProviderScope(overrides: [...])`. The default
/// throws a clear error if you forgot to wire it, which tends to save time vs.
/// a mysterious null.
final audioHandlerProvider = Provider<FlocAudioHandler>(
  (ref) => throw UnimplementedError(
    'audioHandlerProvider must be overridden with a FlocAudioHandler '
    'created via AudioService.init() at app start',
  ),
);

/// Current playback queue. Re-emits every time the handler mutates it
/// (loadQueue / skip / mode change / resolver fallback). Null when idle.
final playbackQueueProvider = StreamProvider<PlaybackQueue?>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  // Seed with current value so widgets don't flash empty.
  return Stream.value(handler.flocQueue).asyncExpand(
    (_) async* {
      yield handler.flocQueue;
      yield* handler.queueStream;
    },
  );
});

/// Playback state (playing / paused / loading / error). Re-broadcasts the
/// audio_service PlaybackState stream.
final playbackStateProvider = StreamProvider<PlaybackState>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.playbackState;
});

/// Position of the current track. 1Hz updates are enough for a mini-player
/// progress bar; ui can watch this and drive seek previews itself.
final playbackPositionProvider = StreamProvider<Duration>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.positionStream;
});

final playbackDurationProvider = StreamProvider<Duration?>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.durationStream;
});

/// Convenience: `true` while the player actively outputs audio.
final isPlayingProvider = StreamProvider<bool>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.playingStream;
});
