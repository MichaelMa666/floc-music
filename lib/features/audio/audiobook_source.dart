import 'audiobook_models.dart';

/// A pluggable 有声 (audiobook) backend. Each site (ting39, ting55, …)
/// implements this so the player, detail page and search all work against one
/// shape regardless of how the site is scraped. Concrete implementations own
/// all their HTML/JSON parsing; the app only ever sees [AudioBook] /
/// [AudioEpisode] and streamable URLs.
abstract class AudiobookSource {
  /// Stable id, matches [AudioBook.source] ('ting39' | 'bili' | 'ting55' |
  /// 'qtfm').
  String get sourceId;

  /// Episodes returned per directory page. Sources that list every episode on
  /// one page use a large sentinel so [pageForIndex] always resolves to 1.
  int get episodesPerPage;

  /// Whether keyword search should query this source. A source can be kept
  /// registered for already-saved books (bookmarks/resume keep playing) while
  /// being excluded from new searches.
  bool get includeInSearch => true;

  /// Whether this source needs a per-session directory token refreshed before
  /// paging episodes (ting39's rotating dirPath). Most sources don't.
  bool get needsDirToken => false;

  /// Headers the audio CDN requires when downloading [resolveAudioUrl].
  Map<String, String>? get downloadHeaders => null;

  /// Which 1-based directory page holds the episode at global [index].
  int pageForIndex(int index) => (index ~/ episodesPerPage) + 1;

  /// Search audiobooks by keyword → lightweight [AudioBook]s (tagged with
  /// [sourceId]). Detail-only fields fill in later via [bookDetail].
  Future<List<AudioBook>> search(String keyword);

  /// Fetch a book's detail page (cover/intro/author/total + any dir token).
  Future<AudioBook> bookDetail(String bookId);

  /// Fetch one page of the chapter list; episodes carry their *global*
  /// [AudioEpisode.index] so callers can window/merge without crawling.
  Future<List<AudioEpisode>> episodePage(AudioBook book, int page);

  /// Resolve the streamable audio URL for [bookId]/[cid]. The returned URL is
  /// typically a time-limited signed CDN link that can expire mid-play.
  Future<String> resolveAudioUrl(String bookId, String cid);

  /// The URL to hand to the player. Same as [resolveAudioUrl] unless the
  /// source's files need adapting before the platform player can stream them.
  Future<String> resolvePlaybackUrl(String bookId, String cid) =>
      resolveAudioUrl(bookId, cid);
}

/// Registry of the available audiobook sources, keyed by [AudiobookSource.sourceId].
/// Injected as a singleton; the player and pages route by [AudioBook.source].
class AudiobookSources {
  AudiobookSources(List<AudiobookSource> sources)
    : all = List.unmodifiable(sources),
      _byId = {for (final s in sources) s.sourceId: s};

  /// All sources, in the order search results interleave.
  final List<AudiobookSource> all;
  final Map<String, AudiobookSource> _byId;

  AudiobookSource? byId(String id) => _byId[id];

  /// The source that produced [book]; falls back to the first registered
  /// source if the tag is unknown (e.g. a bookmark from a removed source).
  AudiobookSource forBook(AudioBook book) => _byId[book.source] ?? all.first;
}

/// Base for audiobook source errors so callers can surface a clean message by
/// type (`e is AudiobookException ? e.message : …`) instead of string-matching.
class AudiobookException implements Exception {
  final String message;
  final int? statusCode;

  /// Whether retrying the same operation may recover (for example, after a
  /// transient network or anti-bot failure). A source can mark a definitive
  /// response such as "this episode is no longer available" as non-retryable.
  final bool retryable;

  const AudiobookException(
    this.message, {
    this.statusCode,
    this.retryable = true,
  });
  @override
  String toString() => '$runtimeType: $message';
}
