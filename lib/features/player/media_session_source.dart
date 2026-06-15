import 'package:audio_service/audio_service.dart';

/// A secondary audio source — the 有声 (audiobook) player — that the single
/// [audio_service] media session can mirror while it's active.
///
/// `audio_service` only supports one [BaseAudioHandler], and that handler is
/// what owns the Android foreground service, the lock-screen / notification
/// media session, and the CPU wakelock. A player that lives *outside* the
/// handler (a bare [AudioPlayer]) gets none of that, so the OS suspends or
/// kills it once the screen turns off. Routing the audiobook through the
/// music handler via this interface keeps it alive in the background and gives
/// it lock-screen controls.
abstract class MediaSessionSource {
  Stream<bool> get playingStream;
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<MediaItem?> get mediaItemStream;

  bool get playing;
  Duration get position;
  Duration get bufferedPosition;
  double get speed;
  bool get hasNext;
  bool get hasPrev;
  MediaItem? get currentMediaItem;

  Future<void> play();
  Future<void> pause();
  Future<void> seekTo(Duration position);
  Future<void> skipNext();
  Future<void> skipPrev();
  Future<void> stopSource();
}
