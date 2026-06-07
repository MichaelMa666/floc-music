import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/storage/database.dart';
import '../../music_sdk/types.dart';
import 'mode_preferences.dart';
import 'play_url_resolver.dart';
import 'playback_queue.dart';

/// Combined just_audio + audio_service handler for floc_music.
///
/// Wraps a [AudioPlayer] with media-session support (lock-screen controls,
/// headphone remote, Android notification) and exposes queue transitions via
/// [loadQueue], [playCurrent], [skipToNext], [skipToPrevious], and mode
/// changes. Keeps [PlaybackModePreferences] in sync on every mode update.
///
/// This class can't be unit-tested without a real Flutter engine (both
/// audio_service and just_audio touch platform channels). The interesting
/// logic lives in pure-Dart siblings — [PlaybackQueue] and [PlayUrlResolver] —
/// so tests cover the moving parts.
class FlocAudioHandler extends BaseAudioHandler with SeekHandler {
  FlocAudioHandler({
    required PlayUrlResolver resolver,
    required PlaybackModePreferences modePreferences,
    RecentPlayedDao? recentPlayedDao,
    Quality defaultQuality = Quality.q320k,
  })  : _resolver = resolver,
        _modePrefs = modePreferences,
        _recentDao = recentPlayedDao,
        _quality = defaultQuality {
    _wireJustAudioToAudioService();
  }

  final AudioPlayer _player = AudioPlayer();
  final PlayUrlResolver _resolver;
  final PlaybackModePreferences _modePrefs;
  final RecentPlayedDao? _recentDao;
  final Quality _quality;

  PlaybackQueue? _queue;
  PlaybackQueue? get flocQueue => _queue;

  /// Invoked right before this handler starts producing audio. The 有声
  /// audiobook player wires its own `pause` here so the two independent
  /// players never talk over each other (they share one audio output).
  void Function()? onWillPlay;

  final StreamController<PlaybackQueue?> _queueController =
      StreamController<PlaybackQueue?>.broadcast();

  /// Broadcast of queue transitions. UI providers listen to this to update
  /// the mini-player + full-screen page.
  Stream<PlaybackQueue?> get queueStream => _queueController.stream;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<bool> get playingStream => _player.playingStream;

  // ---- Queue entry points ---------------------------------------------------

  /// Load a brand-new queue and start playing the current song.
  Future<void> loadQueue(PlaybackQueue queue) async {
    _updateQueue(queue);
    await playCurrent();
  }

  /// Tap a song from search → add it to the existing queue and play it.
  ///
  /// If nothing is playing yet, we create a single-song search queue like
  /// before. If a queue already exists, the song is appended to the end
  /// (keeping history for prev/next) and we jump to it. If the same song
  /// is already in the queue we just jump — no duplicates.
  Future<void> enqueueAndPlay(MusicInfo song) async {
    final q = _queue;
    if (q == null) {
      await loadQueue(PlaybackQueue.search(song));
      return;
    }
    final existing = q.items.indexWhere((e) => e.id == song.id);
    if (existing >= 0) {
      if (existing == q.currentIndex) {
        await playCurrent();
        return;
      }
      _updateQueue(q.jumpTo(existing));
    } else {
      _updateQueue(q.appendAndJump(song));
    }
    await playCurrent();
  }

  /// (Re)fetch the URL for [queue.current] and start playback. Used after
  /// load, after next/prev, and after on-track-ended.
  Future<void> playCurrent() async {
    final q = _queue;
    if (q == null) return;
    onWillPlay?.call();
    try {
      final resolved = await _resolver.resolve(q.current, _quality);
      if (resolved.info.id != q.current.id) {
        _updateQueue(q.replaceCurrent(resolved.info));
      }
      mediaItem.add(_toMediaItem(resolved.info));
      await _setSource(resolved.url.url);
      await _player.play();
      // Record into the 最近播放 table (dedup + 100-cap handled by DAO).
      // Failure here is non-fatal — we just lose an entry on the recents
      // carousel; playback continues.
      try {
        await _recentDao?.record(resolved.info);
      } catch (_) {}
    } catch (e) {
      // Surface the error via playbackState's processingState so UI can show
      // a failure indicator, then stop so the user isn't left with a stale
      // "playing" chip.
      playbackState.add(
        playbackState.value.copyWith(
          processingState: AudioProcessingState.error,
          errorMessage: '$e',
        ),
      );
      await _player.stop();
    }
  }

  @override
  Future<void> play() {
    onWillPlay?.call();
    return _player.play();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    final q = _queue;
    if (q == null || !q.canGoNext) return;
    _updateQueue(q.next());
    await playCurrent();
  }

  /// Stop playback and clear the queue. Broadcasts a null queue so the mini
  /// player collapses and the queue-based UI goes back to its empty state.
  Future<void> clearQueue() async {
    await _player.stop();
    _updateQueue(null);
    mediaItem.add(null);
  }

  void _updateQueue(PlaybackQueue? queue) {
    _queue = queue;
    _queueController.add(queue);
  }

  /// Remove a single song from the queue (long-press action in the queue
  /// bottom sheet). Clears the whole queue if it was the last song; plays
  /// the new current-index song if the removed one was the active track.
  Future<void> removeAt(int index) async {
    final q = _queue;
    if (q == null) return;
    if (index < 0 || index >= q.items.length) return;
    final removingActive = index == q.currentIndex;
    final updated = q.removeAt(index);
    if (updated == null) {
      await clearQueue();
      return;
    }
    _updateQueue(updated);
    if (removingActive) {
      await playCurrent();
    }
  }

  /// Jump to a specific queue index (used by the queue bottom sheet).
  Future<void> skipToIndex(int index) async {
    final q = _queue;
    if (q == null) return;
    if (index < 0 || index >= q.items.length) return;
    if (index == q.currentIndex) return;
    _updateQueue(q.jumpTo(index));
    await playCurrent();
  }

  @override
  Future<void> skipToPrevious() async {
    final q = _queue;
    if (q == null || !q.canGoPrev) return;
    _updateQueue(q.prev());
    await playCurrent();
  }

  /// Change playback mode. No-op on search queues (UI spec hides the button).
  /// Persists the new mode when the current queue isn't a search queue.
  Future<void> setMode(PlaybackMode mode) async {
    final q = _queue;
    if (q == null) return;
    final updated = q.withMode(mode);
    if (identical(updated, q)) return;
    _updateQueue(updated);
    if (updated.source != QueueSource.search) {
      await _modePrefs.save(mode);
    }
  }

  /// Feed the just_audio player the right way for the URL scheme:
  ///   - file:// → [setFilePath]. AVPlayer on iOS is fussy about file URLs
  ///     passed through setUrl (throws -11829 on some paths), and
  ///     [setFilePath] bypasses that by going through AVURLAsset directly.
  ///   - anything else → [setUrl] as before.
  Future<void> _setSource(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.scheme == 'file') {
      await _player.setFilePath(uri.toFilePath());
    } else {
      await _player.setUrl(url);
    }
  }

  // ---- just_audio → audio_service wiring -----------------------------------

  void _wireJustAudioToAudioService() {
    _player.playbackEventStream.listen(_broadcastState);
    _player.processingStateStream.listen((state) async {
      if (state == ProcessingState.completed) {
        await _onTrackCompleted();
      }
    });
  }

  Future<void> _onTrackCompleted() async {
    final q = _queue;
    if (q == null) return;
    if (q.mode == PlaybackMode.singleLoop || q.items.length == 1) {
      await _player.seek(Duration.zero);
      await _player.play();
      return;
    }
    _updateQueue(q.advance());
    await playCurrent();
  }

  void _broadcastState(PlaybackEvent event) {
    final playing = _player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {MediaAction.seek},
        androidCompactActionIndices: const [0, 1, 2],
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[_player.processingState]!,
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: _queue?.currentIndex,
      ),
    );
  }

  MediaItem _toMediaItem(MusicInfo info) => MediaItem(
    id: info.id,
    title: info.name,
    artist: info.singer,
    album: info.meta.albumName.isEmpty ? null : info.meta.albumName,
    artUri: (info.meta.picUrl != null && info.meta.picUrl!.isNotEmpty)
        ? Uri.tryParse(info.meta.picUrl!)
        : null,
    duration: info.interval,
  );

  Future<void> dispose() async {
    await _queueController.close();
    await _player.dispose();
  }
}
