import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/storage/database.dart';
import '../player/media_session_source.dart';
import 'audio_cache_manager.dart';
import 'audiobook_models.dart';
import 'audiobook_source.dart';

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
  bool get canLoadMoreTail => known.isNotEmpty && known.last.index < total - 1;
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
    required AudiobookSources sources,
    required AudioBookmarkDao bookmarkDao,
    required AudioResumeDao resumeDao,
    required AudioCacheManager cache,
    required SharedPreferences prefs,
    Future<void> Function()? onActivate,
    void Function()? onDeactivate,
  }) : _sources = sources,
       _bookmarkDao = bookmarkDao,
       _resumeDao = resumeDao,
       _cache = cache,
       _prefs = prefs,
       _onActivate = onActivate,
       _onDeactivate = onDeactivate {
    _skipIntro = Duration(milliseconds: prefs.getInt(_kIntroKey) ?? 0);
    _skipOutro = Duration(milliseconds: prefs.getInt(_kOutroKey) ?? 0);
    _wire();
  }

  final AudiobookSources _sources;

  /// The source backing the current book. Only valid once [_book] is set (all
  /// call sites below run after a book is loaded).
  AudiobookSource get _src => _sources.forBook(_book!);
  final AudioBookmarkDao _bookmarkDao;
  final AudioResumeDao _resumeDao;
  final AudioCacheManager _cache;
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

  // 自动缓存后续剧集 — off unless the user turns it on in Settings; downloads are
  // otherwise only ever started by hand.
  static const _kAutoCacheKey = 'audio_auto_cache';
  bool get autoCache => _prefs.getBool(_kAutoCacheKey) ?? false;
  Future<void> setAutoCache(bool on) => _prefs.setBool(_kAutoCacheKey, on);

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
  bool _restoredPending = false;
  Duration _restoredPosition = Duration.zero;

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
  // How often steady playback checkpoints resume progress to the DB. Deliberately
  // coarse — key transitions persist immediately regardless (see [_wire]).
  static const _persistEvery = Duration(seconds: 30);
  DateTime? _lastSaved;
  // Auto reload-on-error is both debounced AND capped. ting39 hands back a
  // time-limited signed CDN URL (kuwo mirror); once it expires mid-play the
  // stream errors, and without a cap we'd re-resolve (two HTTP hops + up to 4
  // retries) every few seconds *forever* in the background — the main
  // background battery drain. After [_maxAutoReloads] failures inside the same
  // trouble window we stop and wait for a manual 刷新. Any user action
  // (刷新 / 切集 / play) resets the budget via [_resetAutoReload].
  static const _autoReloadDebounce = Duration(seconds: 8);
  static const _autoReloadHealthyGap = Duration(seconds: 60);
  static const _maxAutoReloads = 3;
  DateTime? _lastAutoReload;
  int _autoReloadCount = 0;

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
      // Coarse periodic checkpoint only — pause / 切集 / 片尾 / stop each persist
      // immediately, so a 30s cadence loses at most a few seconds of resume
      // accuracy while cutting background SQLite write-wakeups ~6× (the old 5s
      // cadence woke the CPU + disk 12×/min for the whole listening session).
      if (_lastSaved != null && stamp.difference(_lastSaved!) < _persistEvery) {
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

  /// Restore the last listening snapshot without starting audio or touching
  /// the network. The first play action resolves a local/network source.
  Future<void> restoreLastSession() async {
    final saved = await _resumeDao.latest();
    if (saved == null || saved.episode.cid.isEmpty) return;
    _book = saved.book;
    _total = saved.totalEpisodes;
    _index = saved.episode.index;
    _current = saved.episode;
    _known[saved.episode.index] = saved.episode;
    _restoredPosition = saved.position;
    _restoredPending = true;
    _emit(resolving: false);
  }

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
    _resetAutoReload();
    _restoredPending = false;
    // Fresh book → reset the loaded episode window.
    if (_book?.key != book.key) {
      _known.clear();
    }
    _book = book;
    _total = total > 0 ? total : (book.totalEpisodes ?? 0);
    _index = index;
    _current =
        _known[index] ??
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
    _resetAutoReload();
    var ep = _known[index];
    if (ep == null) {
      final cached = await _cacheEntryAt(index);
      if (cached != null) {
        ep = cached;
        _known[index] = cached;
      }
    }
    if (ep == null) {
      // Need its cid → load the page that contains it. Show a spinner while
      // we fetch (crossing a page boundary on next / 选集 hits the network).
      _index = index;
      _current = AudioEpisode(cid: '', title: '第 ${index + 1} 集', index: index);
      _setStatus('加载目录…');
      // Bounded — a stuck directory fetch must not hang episode switching; if
      // it times out we fall through to the "找不到该集" error below.
      try {
        await _loadPage(
          _src.pageForIndex(index),
        ).timeout(const Duration(seconds: 30));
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
    if (_restoredPending) {
      _restoredPending = false;
      final ep = _current;
      if (ep != null) {
        await _playAt(
          _index,
          ep.cid,
          title: ep.title,
          startAt: _restoredPosition,
        );
      }
      return;
    }
    if (_player.playing) {
      await pause();
    } else {
      await _onActivate?.call();
      _player.play(); // don't await — play() completes only when playback ends
    }
  }

  @override
  Future<void> play() async {
    if (_restoredPending) {
      await togglePlay();
      return;
    }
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
  /// Surfaced as the 刷新 button — a deliberate user action, so it clears the
  /// auto-reload budget and gives the episode a fresh set of retries. The
  /// automatic on-error path uses [_reloadCurrent] directly (no reset) so a
  /// dead stream can't refill its own budget and spin forever.
  Future<void> reload() async {
    _resetAutoReload();
    await _reloadCurrent();
  }

  Future<void> _reloadCurrent() async {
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

  void _resetAutoReload() {
    _autoReloadCount = 0;
    _lastAutoReload = null;
  }

  Future<void> stop() async {
    await _player.stop();
    _book = null;
    _current = null;
    _known.clear();
    _restoredPending = false;
    _onDeactivate?.call();
    _emitNull();
  }

  /// Append the next directory page to the loaded window (选集 "加载更多").
  Future<void> loadMoreEpisodes() async {
    if (_book == null) return;
    if (_known.isEmpty) {
      await _loadPage(_src.pageForIndex(_index));
      return;
    }
    final maxIdx = _known.keys.reduce((a, b) => a > b ? a : b);
    if (maxIdx >= _total - 1) return;
    await _loadPage(_src.pageForIndex(maxIdx + 1));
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
    id: '${now.book.key}#${now.index}',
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
    _current =
        _known[index] ??
        AudioEpisode(
          cid: cid,
          title: title ?? '第 ${index + 1} 集',
          index: index,
        );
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
    // If the decoder rejects a cached file, never select it again during this
    // play operation. Otherwise all retries reopen the same bad file and the
    // online source is never attempted.
    var ignoreLocalCache = false;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      var usingLocalCache = false;
      try {
        lastPhase = 'resolve';
        final episode = _current!;
        final localPath = ignoreLocalCache
            ? null
            : await _cache.localPath(book, episode);
        final Uri uri;
        if (localPath != null) {
          usingLocalCache = true;
          _setStatus('读取本地缓存…');
          uri = Uri.file(localPath);
        } else {
          _setStatus('解析音频 ($attempt/$maxAttempts)…');
          // The player.html hop is slow (~10s) and the guard can retry; give it
          // headroom but never wait forever — a stuck await is an endless spinner.
          final url = await _src
              .resolvePlaybackUrl(book.id, cid)
              .timeout(const Duration(seconds: 25));
          uri = Uri.parse(url);
        }
        if (token != _resolveToken) return;
        lastPhase = 'load';
        _setStatus('加载音频 ($attempt/$maxAttempts)…');
        // setAudioSource completes once the source is loaded (returns its
        // duration) — that's our "ready" signal. just_audio's play() Future
        // only completes when playback *ends*, so it must NOT be awaited or
        // the resolving flag would never clear. Cap it too: an iOS-incompatible
        // stream can sit "loading" forever without ever erroring or readying.
        final dur = await _player
            .setAudioSource(AudioSource.uri(uri))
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
        if (autoCache) {
          unawaited(
            _cache.cacheNext(
              book,
              startIndex: index,
              totalEpisodes: _total,
              known: _known.values.toList(),
              automatic: true,
            ),
          );
        }
        return;
      } catch (e) {
        if (token != _resolveToken) return;
        lastError = e;
        if (usingLocalCache) {
          // The cache cannot help this playback anymore. Remove it so future
          // plays and this operation's next attempt resolve a fresh URL.
          ignoreLocalCache = true;
          try {
            await _cache.discard(book, _current!);
          } catch (_) {
            // Cleanup is best-effort; ignoreLocalCache still guarantees the
            // current retry proceeds via the network.
          }
          lastPhase = 'resolve';
          _setStatus('本地缓存不可用，切换在线音源…');
        }
        if (e is AudiobookException && !e.retryable) break;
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
    if (_book == null) return;
    final page = _src.pageForIndex(index);
    _loadPage(page);
    final nextIdx = index + 1;
    if (_total > 0 &&
        nextIdx < _total &&
        !_known.containsKey(nextIdx) &&
        _src.pageForIndex(nextIdx) != page) {
      _loadPage(page + 1);
    }
  }

  Future<void> _loadPage(int page) async {
    if (page < 1 || _book == null) return;
    if (_pagesLoading.contains(page)) return;
    final firstIdx = (page - 1) * _src.episodesPerPage;
    if (_known.containsKey(firstIdx)) return; // already have this page
    _pagesLoading.add(page);
    try {
      await _ensureDirPath();
      final book = _book;
      if (book == null) return;
      final eps = await _src.episodePage(book, page);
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
  /// book page once to get a fresh one. Sources that don't use a dir token
  /// (ting55) skip this entirely.
  Future<void> _ensureDirPath() async {
    final book = _book;
    if (book == null) return;
    if (!_src.needsDirToken) return;
    if (book.dirPath != null && book.dirPath!.isNotEmpty) return;
    final detail = await _src.bookDetail(book.id);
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
    final last = _lastAutoReload;
    if (last != null) {
      final since = now.difference(last);
      // Still inside the debounce window → a burst of errors from the same
      // failure; ignore so we don't stack reloads.
      if (since < _autoReloadDebounce) return;
      // Played fine for a good while before failing again → treat as a fresh
      // problem and restore the full retry budget.
      if (since > _autoReloadHealthyGap) _autoReloadCount = 0;
    }
    if (_autoReloadCount >= _maxAutoReloads) {
      // Give up auto-retrying — a dead stream must not keep re-resolving in the
      // background. The user can tap 刷新 to try again (which resets the budget).
      _emit(resolving: false, error: '${_friendly(e)}（多次重试失败，请手动刷新）');
      return;
    }
    _autoReloadCount++;
    _lastAutoReload = now;
    _emit(resolving: true);
    _reloadCurrent();
  }

  Future<void> _persist(Duration position) async {
    final book = _book;
    final ep = _current;
    if (book == null || ep == null) return;
    try {
      await _resumeDao.save(
        book: book,
        totalEpisodes: _total,
        episode: ep,
        position: position,
      );
      await _bookmarkDao.updateProgress(
        book.key,
        episodeIndex: _index,
        episodeCid: ep.cid,
        episodeTitle: ep.title,
        positionMs: position.inMilliseconds,
      );
    } catch (_) {
      // Non-fatal: playback must never stop because a checkpoint failed.
    }
  }

  Future<AudioEpisode?> _cacheEntryAt(int index) async {
    final book = _book;
    if (book == null) return null;
    try {
      return await _cache.episodeAt(book.key, index);
    } catch (_) {
      return null;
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

  String _friendly(Object e) => e is AudiobookException ? e.message : '播放失败';

  Future<void> dispose() async {
    _sleepTicker?.cancel();
    await _sleepController.close();
    await _nowController.close();
    await _player.dispose();
  }
}
