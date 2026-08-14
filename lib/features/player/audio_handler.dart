import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/storage/database.dart';
import '../../music_sdk/types.dart';
import 'media_session_source.dart';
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
  }) : _resolver = resolver,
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

  // ---- 有声 bridge ----------------------------------------------------------
  // The audiobook player lives outside this handler but shares the one media
  // session. While it's active we mirror its state into [playbackState] /
  // [mediaItem] (so the foreground service, lock-screen controls and wakelock
  // stay alive in the background) and route transport commands to it.
  MediaSessionSource? _external;
  bool _externalActive = false;
  final List<StreamSubscription<dynamic>> _externalSubs = [];
  // Anchor of the last media-session broadcast, used to skip per-tick
  // re-broadcasts during steady playback (see [_onExternalPosition]).
  Duration? _extBroadcastPos;
  DateTime? _extBroadcastAt;

  bool get isExternalActive => _externalActive;

  /// Register the 有声 player so the media session can mirror it.
  void attachExternalSource(MediaSessionSource source) => _external = source;

  /// The audiobook took over the audio output: stop the music player, mirror
  /// the audiobook's state into the media session and route transport to it.
  void activateExternal() {
    final ext = _external;
    if (ext == null || _externalActive) return;
    _externalActive = true;
    _player.stop(); // free the music player; the two share one output
    mediaItem.add(ext.currentMediaItem);
    _externalSubs
      ..add(ext.playingStream.listen((_) => _broadcastExternalState()))
      ..add(ext.positionStream.listen(_onExternalPosition))
      ..add(ext.durationStream.listen((_) => _broadcastExternalState()))
      ..add(
        ext.mediaItemStream.listen((m) {
          if (_externalActive) mediaItem.add(m);
        }),
      );
    _broadcastExternalState();
  }

  /// The audiobook relinquished the output (it stopped, or the music player is
  /// about to start): stop mirroring and hand the media session back.
  void deactivateExternal() {
    if (!_externalActive) return;
    _externalActive = false;
    for (final s in _externalSubs) {
      s.cancel();
    }
    _externalSubs.clear();
    _extBroadcastPos = null;
    _extBroadcastAt = null;
  }

  /// The audiobook's `positionStream` ticks ~5×/sec. audio_service already
  /// extrapolates the lock-screen scrubber from the last `updatePosition` +
  /// `speed` + wall-clock, so re-broadcasting on every tick is pure waste — it
  /// hammers the platform media-session channel for the whole listening
  /// session and is the main reason Android flags background battery use.
  ///
  /// Only re-anchor when the position can't be explained by steady playback
  /// (a seek, an auto-advance, or a buffering stall) or after a long quiet
  /// gap. During normal playback this drops broadcasts from ~5/sec to ~0.
  void _onExternalPosition(Duration pos) {
    final ext = _external;
    if (ext == null || !_externalActive) return;
    final lastPos = _extBroadcastPos;
    final lastAt = _extBroadcastAt;
    if (lastPos != null && lastAt != null) {
      final elapsed = DateTime.now().difference(lastAt);
      final expected = lastPos + elapsed * ext.speed;
      final drift = (pos - expected).abs();
      if (drift < const Duration(seconds: 2) &&
          elapsed < const Duration(seconds: 10)) {
        return;
      }
    }
    _broadcastExternalState();
  }

  void _broadcastExternalState() {
    final ext = _external;
    if (ext == null || !_externalActive) return;
    _extBroadcastPos = ext.position;
    _extBroadcastAt = DateTime.now();
    final playing = ext.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {MediaAction.seek},
        androidCompactActionIndices: const [0, 1, 2],
        processingState: AudioProcessingState.ready,
        playing: playing,
        updatePosition: ext.position,
        bufferedPosition: ext.bufferedPosition,
        speed: ext.speed,
        queueIndex: null,
      ),
    );
  }

  final StreamController<PlaybackQueue?> _queueController =
      StreamController<PlaybackQueue?>.broadcast();
  final StreamController<String> _errorController =
      StreamController<String>.broadcast();

  /// Broadcast of queue transitions. UI providers listen to this to update
  /// the mini-player + full-screen page.
  Stream<PlaybackQueue?> get queueStream => _queueController.stream;
  Stream<String> get errorStream => _errorController.stream;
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
      _errorController.add(_playbackErrorMessage(e));
      await _player.stop();
    }
  }

  String _playbackErrorMessage(Object error) {
    if (error is BlockedUrlException) return '播放失败：代理 IP 被限制';
    if (error is RateLimitedUrlException) return '播放失败：代理请求过于频繁';
    if (error is UnsupportedQualityException) return '播放失败：代理不支持当前音质';
    if (error is UrlNotFoundException) {
      final detail = error.message;
      if (detail.contains('NetworkUrlException')) {
        return '播放失败：无法连接播放代理';
      }
      if (detail.contains('BlockedUrlException')) {
        return '播放失败：代理 IP 被限制';
      }
      if (detail.contains('RateLimitedUrlException')) {
        return '播放失败：代理请求过于频繁';
      }
      return '播放失败：所有音源均未取得播放地址';
    }
    if (error is NetworkUrlException) return '播放失败：无法连接播放代理';
    return '播放失败：${error.toString()}';
  }

  @override
  Future<void> play() {
    if (_externalActive) return _external!.play();
    onWillPlay?.call();
    return _player.play();
  }

  @override
  Future<void> pause() {
    if (_externalActive) return _external!.pause();
    return _player.pause();
  }

  @override
  Future<void> stop() async {
    if (_externalActive) {
      await _external!.stopSource();
      return;
    }
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) {
    if (_externalActive) return _external!.seekTo(position);
    return _player.seek(position);
  }

  @override
  Future<void> skipToNext() async {
    if (_externalActive) {
      await _external!.skipNext();
      return;
    }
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
    if (_externalActive) {
      await _external!.skipPrev();
      return;
    }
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
      if (_externalActive) return; // audiobook owns the session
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
    if (_externalActive) return; // the media session mirrors the audiobook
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
    deactivateExternal();
    await _queueController.close();
    await _player.dispose();
  }
}
