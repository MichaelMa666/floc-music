import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/storage/database.dart';
import '../player/media_session_source.dart';
import 'ting39/ting39_models.dart';
import 'ting39/ting39_source.dart';

/// Immutable snapshot of what the audiobook player is doing right now. Null
/// (from the player) means nothing is loaded.
///
/// [known] is the *windowed* set of episodes loaded so far (sorted by index),
/// not necessarily the whole book — episodes load lazily around the current
/// position. [total] is the real episode count (from the book page), so
/// next/prev work even past the loaded window.
class AudioBookNowPlaying {
  final AudioBook book;
  final int index;
  final int total;
  final AudioEpisode episode;
  final List<AudioEpisode> known;

  /// True while the current episode's audio URL is being resolved (two guarded
  /// fetches) before playback starts.
  final bool resolving;
  final String? error;

  /// Live human-readable progress while [resolving] (phase + attempt), shown on
  /// the loading screen so a long load is legible instead of a mystery spinner.
  final String? status;

  const AudioBookNowPlaying({
    required this.book,
    required this.index,
    required this.total,
    required this.episode,
    required this.known,
    this.resolving = false,
    this.error,
    this.status,
  });

  bool get hasNext => total > 0 && index < total - 1;
  bool get hasPrev => index > 0;

  /// Whether more episodes can be appended to the tail of [known] (used by the
  /// 选集 list's "加载更多").
  bool get canLoadMoreTail =>
      known.isNotEmpty && known.last.index < total - 1;
}

/// Standalone audiobook player — its own [AudioPlayer]. Each episode is loaded
/// as a single audio source; advancing (auto at end-of-episode, or via
/// next/prev) always does a *fresh* resolve of that episode's URL. We don't
/// pre-buffer the next episode: ting39's signed URLs are flaky enough that a
/// pre-resolved one often goes stale before we reach it, so the only reliable
/// path is to resolve on demand (the same thing the 刷新 button does). Plays by
/// `(bookId, cid)` so it can start without the full episode list, then loads
/// episodes lazily (one 50-item directory page at a time) around the current
/// position for prev/next/选集. Persists resume progress (episode index +
/// offset) to [AudioBookmarkDao].
///
/// The player shares the one [audio_service] media session with the music
/// handler by implementing [MediaSessionSource]: [onActivate] pauses the music
/// handler and asks it to mirror this player (which is what keeps the Android
/// foreground service + wakelock alive in the background), and [onDeactivate]
/// hands the session back when this player stops.
class AudioBookPlayer implements MediaSessionSource {
  AudioBookPlayer({
    required Ting39Source source,
    required AudioBookmarkDao dao,
    required SharedPreferences prefs,
    Future<void> Function()? onActivate,
    void Function()? onDeactivate,
  })  : _source = source,
        _dao = dao,
        _prefs = prefs,
        _onActivate = onActivate,
        _onDeactivate = onDeactivate {
    _skipIntro = Duration(milliseconds: prefs.getInt(_kIntroKey) ?? 0);
    _skipOutro = Duration(milliseconds: prefs.getInt(_kOutroKey) ?? 0);
    _wire();
  }

  final Ting39Source _source;
  final AudioBookmarkDao _dao;
  final SharedPreferences _prefs;
  final Future<void> Function()? _onActivate;
  final void Function()? _onDeactivate;
  final AudioPlayer _player = AudioPlayer();

  // 掐头去尾 — skip this much off the start (片头) and end (片尾) of every
  // episode; outro triggers auto-advance early. Persisted globally.
  static const _kIntroKey = 'audio_skip_intro_ms';
  static const _kOutroKey = 'audio_skip_outro_ms';
  Duration _skipIntro = Duration.zero;
  Duration _skipOutro = Duration.zero;
  bool _outroDone = false;
  Duration get skipIntro => _skipIntro;
  Duration get skipOutro => _skipOutro;

  Future<void> setSkipIntro(Duration d) async {
    _skipIntro = d < Duration.zero ? Duration.zero : d;
    await _prefs.setInt(_kIntroKey, _skipIntro.inMilliseconds);
  }

  Future<void> setSkipOutro(Duration d) async {
    _skipOutro = d < Duration.zero ? Duration.zero : d;
    await _prefs.setInt(_kOutroKey, _skipOutro.inMilliseconds);
  }

  // 定时关闭 (sleep timer): pauses playback when it elapses. Ticks once a
  // second so the UI can show a live countdown.
  Timer? _sleepTicker;
  DateTime? _sleepEndsAt;
  final StreamController<Duration?> _sleepController =
      StreamController<Duration?>.broadcast();
  Stream<Duration?> get sleepRemainingStream => _sleepController.stream;

  Duration? get sleepRemaining {
    final end = _sleepEndsAt;
    if (end == null) return null;
    final rem = end.difference(DateTime.now());
    return rem > Duration.zero ? rem : Duration.zero;
  }

  /// Set (or, with null/zero, cancel) the sleep timer.
  void setSleepTimer(Duration? d) {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    if (d == null || d <= Duration.zero) {
      _sleepEndsAt = null;
      _sleepController.add(null);
      return;
    }
    _sleepEndsAt = DateTime.now().add(d);
    _sleepController.add(d);
    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final rem = sleepRemaining;
      if (rem == null) return;
      if (rem <= Duration.zero) {
        _sleepTicker?.cancel();
        _sleepTicker = null;
        _sleepEndsAt = null;
        _sleepController.add(null);
        pause();
      } else {
        _sleepController.add(rem);
      }
    });
  }

  final StreamController<AudioBookNowPlaying?> _nowController =
      StreamController<AudioBookNowPlaying?>.broadcast();

  // ---- mutable state --------------------------------------------------------
  AudioBook? _book;
  int _total = 0;
  int _index = 0;
  AudioEpisode? _current;
  final Map<int, AudioEpisode> _known = {};
  final Set<int> _pagesLoading = {};

  AudioBookNowPlaying? _now;
  AudioBookNowPlaying? get nowPlaying => _now;
  Stream<AudioBookNowPlaying?> get nowPlayingStream => _nowController.stream;

  @override
  Stream<Duration> get positionStream => _player.positionStream;
  @override
  Stream<Duration?> get durationStream => _player.durationStream;
  @override
  Stream<bool> get playingStream => _player.playingStream;
  @override
  bool get playing => _player.playing;
  @override
  double get speed => _player.speed;
  @override
  Duration get position => _player.position;
  @override
  Duration get bufferedPosition => _player.bufferedPosition;
  @override
  bool get hasNext => _now?.hasNext ?? false;
  @override
  bool get hasPrev => _now?.hasPrev ?? false;

  Duration? get duration => _player.duration;

  // Guards a stale resolve (user skipped again mid-resolve) from setting the
  // wrong source.
  int _resolveToken = 0;
  DateTime? _lastSaved;
  // Throttles automatic reload-on-error so a permanently-dead stream can't spin.
  DateTime? _lastAutoReload;

  void _wire() {
    _player.positionStream.listen((pos) {
      if (_current == null) return;
      final dur = _player.duration;
      // 片尾: once we cross (duration - 片尾) treat the episode as finished and
      // auto-advance early, skipping the trailing narration.
      if (!_outroDone &&
          _skipOutro > Duration.zero &&
          dur != null &&
          dur > _skipOutro &&
          pos >= dur - _skipOutro) {
        _outroDone = true;
        _advanceForOutro();
        return;
      }
      if (!_player.playing) return;
      final stamp = DateTime.now();
      if (_lastSaved != null &&
          stamp.difference(_lastSaved!) < const Duration(seconds: 5)) {
        return;
      }
      _lastSaved = stamp;
      _persist(pos);
    });
    // Episode finished playing → auto-advance to the next one with a fresh
    // resolve (no pre-buffered queue to fall through to anymore).
    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) _onCompleted();
    });
    // A runtime playback error (stream died, signed URL expired mid-play):
    // auto-refresh the current episode, throttled so it can't loop forever.
    _player.playbackEventStream.listen(
      (_) {},
      onError: (Object e, StackTrace _) => _onPlaybackError(e),
    );
  }

  // ---- entry points ---------------------------------------------------------

  /// Open a book at [index]. If [cid] is known (resuming a played book) it
  /// plays immediately; otherwise the containing directory page is loaded
  /// first to discover the cid. Then the surrounding page loads in the
  /// background so prev/next and 选集 have context. [title] seeds the display
  /// until the real one loads.
  Future<void> open(
    AudioBook book, {
    required int index,
    String? cid,
    String? title,
    required int total,
    Duration startAt = Duration.zero,
  }) async {
    // Fresh book → reset the loaded episode window.
    if (_book?.id != book.id) {
      _known.clear();
    }
    _book = book;
    _total = total > 0 ? total : (book.totalEpisodes ?? 0);
    _index = index;
    _current = _known[index] ??
        AudioEpisode(
          cid: cid ?? '',
          title: title ?? '第 ${index + 1} 集',
          index: index,
        );
    // Emit immediately so a freshly-pushed player page shows the book + a
    // loading spinner right away (it never sees a null snapshot and pops).
    _setStatus('准备播放…');
    if (cid != null) {
      await _playAt(index, cid, title: title, startAt: startAt);
    } else {
      await goto(index);
    }
  }

  /// Play a fully-known episode (e.g. tapped in the detail list).
  Future<void> playEpisode(AudioBook book, AudioEpisode episode) {
    _known[episode.index] = episode;
    return open(
      book,
      index: episode.index,
      cid: episode.cid,
      title: episode.title,
      total: book.totalEpisodes ?? 0,
    );
  }

  Future<void> goto(int index) async {
    if (_book == null || index < 0 || (_total > 0 && index >= _total)) return;
    var ep = _known[index];
    if (ep == null) {
      // Need its cid → load the page that contains it. Show a spinner while
      // we fetch (crossing a page boundary on next / 选集 hits the network).
      _index = index;
      _current = AudioEpisode(cid: '', title: '第 ${index + 1} 集', index: index);
      _setStatus('加载目录…');
      // Bounded — a stuck directory fetch must not hang episode switching; if
      // it times out we fall through to the "找不到该集" error below.
      try {
        await _loadPage(Ting39Source.pageForIndex(index))
            .timeout(const Duration(seconds: 30));
      } catch (_) {}
      ep = _known[index];
    }
    if (ep == null) {
      _emit(resolving: false, error: '找不到该集（请重试）');
      return;
    }
    await _playAt(index, ep.cid, title: ep.title);
  }

  Future<void> next() async {
    final now = _now;
    if (now == null || !now.hasNext) return;
    await goto(_index + 1);
  }

  Future<void> previous() async {
    final now = _now;
    if (now == null || !now.hasPrev) return;
    await goto(_index - 1);
  }

  Future<void> togglePlay() async {
    if (_player.playing) {
      await pause();
    } else {
      await _onActivate?.call();
      _player.play(); // don't await — play() completes only when playback ends
    }
  }

  @override
  Future<void> play() async {
    await _onActivate?.call();
    _player.play();
  }

  @override
  Future<void> pause() async {
    await _player.pause();
    await _persist(_player.position);
  }

  Future<void> seek(Duration position) => _player.seek(position);
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> seekTo(Duration position) => _player.seek(position);
  @override
  Future<void> skipNext() => next();
  @override
  Future<void> skipPrev() => previous();
  @override
  Future<void> stopSource() => stop();

  /// Re-resolve and reload the current episode from where it was playing.
  /// Surfaced as a 刷新 button and triggered automatically on a playback error
  /// — both recover from a dead stream or an expired signed URL.
  Future<void> reload() async {
    final book = _book;
    final ep = _current;
    if (book == null || ep == null) return;
    final resumeAt = _player.position;
    if (ep.cid.isEmpty) {
      await goto(_index);
      return;
    }
    await _playAt(_index, ep.cid, title: ep.title, startAt: resumeAt);
  }

  Future<void> stop() async {
    await _player.stop();
    _book = null;
    _current = null;
    _known.clear();
    _onDeactivate?.call();
    _emitNull();
  }

  /// Append the next directory page to the loaded window (选集 "加载更多").
  Future<void> loadMoreEpisodes() async {
    if (_known.isEmpty) {
      await _loadPage(Ting39Source.pageForIndex(_index));
      return;
    }
    final maxIdx = _known.keys.reduce((a, b) => a > b ? a : b);
    if (maxIdx >= _total - 1) return;
    await _loadPage(Ting39Source.pageForIndex(maxIdx + 1));
  }

  // ---- media session bridge -------------------------------------------------

  @override
  MediaItem? get currentMediaItem {
    final now = _now;
    return now == null ? null : _mediaItemFor(now);
  }

  @override
  Stream<MediaItem?> get mediaItemStream =>
      _nowController.stream.map((n) => n == null ? null : _mediaItemFor(n));

  MediaItem _mediaItemFor(AudioBookNowPlaying now) => MediaItem(
        id: '${now.book.id}#${now.index}',
        title: now.episode.title,
        artist: (now.book.author != null && now.book.author!.isNotEmpty)
            ? now.book.author
            : now.book.name,
        album: now.book.name,
        artUri: (now.book.cover != null && now.book.cover!.isNotEmpty)
            ? Uri.tryParse(now.book.cover!)
            : null,
        duration: _player.duration,
      );

  // ---- internals ------------------------------------------------------------

  Future<void> _playAt(
    int index,
    String cid, {
    String? title,
    Duration startAt = Duration.zero,
  }) async {
    final book = _book;
    if (book == null) return;
    final token = ++_resolveToken;
    _index = index;
    _outroDone = false;
    _current = _known[index] ??
        AudioEpisode(cid: cid, title: title ?? '第 ${index + 1} 集', index: index);
    _emit(resolving: true);
    await _onActivate?.call();

    // Resolution / load can fail transiently (反爬验证抖动、限流、签名地址过期).
    // Retry a few times with backoff — the same recovery the user gets by
    // manually switching episodes — and only surface an error if it sticks.
    // Each attempt re-resolves a *fresh* URL, since that's often what expired.
    const maxAttempts = 4;
    Object? lastError;
    // Which phase the latest attempt died in — so the surfaced error tells us
    // (and the user) whether resolution or audio-loading is the culprit.
    var lastPhase = 'resolve';
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        lastPhase = 'resolve';
        _setStatus('解析音频 ($attempt/$maxAttempts)…');
        // The player.html hop is slow (~10s) and the guard can retry; give it
        // headroom but never wait forever — a stuck await is an endless spinner.
        final url = await _source
            .resolveAudioUrl(book.id, cid)
            .timeout(const Duration(seconds: 25));
        if (token != _resolveToken) return;
        lastPhase = 'load';
        _setStatus('加载音频 ($attempt/$maxAttempts)…');
        // setAudioSource completes once the source is loaded (returns its
        // duration) — that's our "ready" signal. just_audio's play() Future
        // only completes when playback *ends*, so it must NOT be awaited or
        // the resolving flag would never clear. Cap it too: an iOS-incompatible
        // stream can sit "loading" forever without ever erroring or readying.
        final dur = await _player
            .setAudioSource(AudioSource.uri(Uri.parse(url)))
            .timeout(const Duration(seconds: 25));
        if (token != _resolveToken) return;
        // 片头: starting fresh → skip the intro; resuming → honour saved offset.
        final seekTo = startAt > Duration.zero ? startAt : _skipIntro;
        if (seekTo > Duration.zero && (dur == null || seekTo < dur)) {
          await _player.seek(seekTo);
        }
        _emit(resolving: false);
        _player.play();
        _lastSaved = null;
        await _persist(seekTo);
        _prefetchWindow(index); // background — load titles for prev/next/选集
        return;
      } catch (e) {
        if (token != _resolveToken) return;
        lastError = e;
        if (attempt < maxAttempts) {
          await Future.delayed(Duration(milliseconds: 700 * attempt));
          if (token != _resolveToken) return;
          // keep the spinner up across retries
        }
      }
    }
    final msg = lastPhase == 'load'
        ? '音频加载失败（音源在本机不兼容或超时）'
        : _friendly(lastError ?? '解析失败');
    _emit(resolving: false, error: msg);
  }

  /// Background-load the page holding [index] (for titles + neighbours) and,
  /// when near a page boundary, the next page so prev/next/选集 has context.
  void _prefetchWindow(int index) {
    final page = Ting39Source.pageForIndex(index);
    _loadPage(page);
    final nextIdx = index + 1;
    if (_total > 0 &&
        nextIdx < _total &&
        !_known.containsKey(nextIdx) &&
        Ting39Source.pageForIndex(nextIdx) != page) {
      _loadPage(page + 1);
    }
  }

  Future<void> _loadPage(int page) async {
    if (page < 1) return;
    if (_pagesLoading.contains(page)) return;
    final firstIdx = (page - 1) * Ting39Source.episodesPerPage;
    if (_known.containsKey(firstIdx)) return; // already have this page
    _pagesLoading.add(page);
    try {
      await _ensureDirPath();
      final book = _book;
      if (book == null) return;
      final eps = await _source.episodePage(book, page);
      for (final e in eps) {
        _known[e.index] = e;
      }
      // Refresh the current episode's title if it was a placeholder.
      final cur = _known[_index];
      if (cur != null) _current = cur;
      _emit(resolving: _now?.resolving ?? false);
    } catch (_) {
      // Non-fatal — prev/next just won't have that page yet.
    } finally {
      _pagesLoading.remove(page);
    }
  }

  /// ting39's chapter-directory token rotates and is never persisted, so a
  /// resumed (saved) book starts with a null [AudioBook.dirPath]. Refetch the
  /// book page once to get a fresh one.
  Future<void> _ensureDirPath() async {
    final book = _book;
    if (book == null) return;
    if (book.dirPath != null && book.dirPath!.isNotEmpty) return;
    final detail = await _source.bookDetail(book.id);
    _book = book.copyWith(
      dirPath: detail.dirPath,
      totalEpisodes: book.totalEpisodes ?? detail.totalEpisodes,
      cover: book.cover ?? detail.cover,
      author: book.author ?? detail.author,
      intro: book.intro ?? detail.intro,
    );
    if (_total <= 0) _total = _book?.totalEpisodes ?? 0;
  }

  /// 片尾 reached: fresh-resolve the next episode, or just persist the finished
  /// position at the end of the book.
  Future<void> _advanceForOutro() async {
    final now = _now;
    if (now == null || !now.hasNext) {
      await _persist(Duration.zero);
      return;
    }
    await goto(_index + 1);
  }

  Future<void> _onCompleted() async {
    final now = _now;
    if (now == null) return;
    if (now.hasNext) {
      await goto(_index + 1);
    } else {
      await _persist(Duration.zero);
    }
  }

  void _onPlaybackError(Object e) {
    if (_book == null || _current == null) return;
    final now = DateTime.now();
    if (_lastAutoReload != null &&
        now.difference(_lastAutoReload!) < const Duration(seconds: 8)) {
      _emit(resolving: false, error: _friendly(e));
      return;
    }
    _lastAutoReload = now;
    _emit(resolving: true);
    reload();
  }

  Future<void> _persist(Duration position) async {
    final book = _book;
    final ep = _current;
    if (book == null || ep == null) return;
    try {
      await _dao.updateProgress(
        book.id,
        episodeIndex: _index,
        episodeCid: ep.cid,
        episodeTitle: ep.title,
        positionMs: position.inMilliseconds,
      );
    } catch (_) {
      // Non-fatal (book may not be saved, or a transient DB error).
    }
  }

  void _emit({required bool resolving, String? error}) {
    final book = _book;
    final ep = _current;
    if (book == null || ep == null) {
      _emitNull();
      return;
    }
    final known = _known.values.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    _now = AudioBookNowPlaying(
      book: book,
      index: _index,
      total: _total,
      episode: _known[_index] ?? ep,
      known: known,
      resolving: resolving,
      error: error,
      status: resolving ? _statusText : null,
    );
    _nowController.add(_now);
  }

  // Live progress text shown while resolving. The leading tag identifies this
  // build so a screenshot confirms which code is actually running.
  static const _buildTag = 'T3';
  String? _statusText;
  void _setStatus(String s) {
    _statusText = '$_buildTag · $s';
    _emit(resolving: true);
  }

  void _emitNull() {
    _now = null;
    _nowController.add(null);
  }

  String _friendly(Object e) {
    final s = e.toString();
    return s.startsWith('Ting39Exception: ')
        ? s.substring('Ting39Exception: '.length)
        : '播放失败';
  }

  Future<void> dispose() async {
    _sleepTicker?.cancel();
    await _sleepController.close();
    await _nowController.close();
    await _player.dispose();
  }
}
