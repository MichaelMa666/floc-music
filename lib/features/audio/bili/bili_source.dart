import '../audiobook_models.dart';
import '../audiobook_source.dart';
import 'bili_client.dart';
import 'bili_stream_server.dart';

/// B站 audiobook source: one video is a book, its 分P are the episodes.
///
/// [AudioBook.id] is the bvid and [AudioEpisode.cid] is the 分P's cid. Only
/// the separate DASH audio file is played; the video is never downloaded.
class BiliSource extends AudiobookSource {
  BiliSource(this._client, this._server);

  final BiliClient _client;
  final BiliStreamServer _server;

  /// 分P lists by bvid, so opening a book doesn't fetch the same video info
  /// for both the detail header and the episode list.
  final Map<String, List<AudioEpisode>> _episodes = {};

  /// Clips shorter than this are trailers/commentary, not audiobooks.
  static const Duration minDuration = Duration(minutes: 10);

  /// Results at least this long are listed ahead of shorter ones.
  static const Duration fullBookDuration = Duration(hours: 1);

  @override
  String get sourceId => 'bili';

  /// Every 分P comes back at once.
  @override
  int get episodesPerPage => 1000000;

  @override
  Map<String, String> get downloadHeaders => BiliClient.headers;

  // ---- Search ---------------------------------------------------------------

  @override
  Future<List<AudioBook>> search(String keyword) async {
    final kw = keyword.trim();
    if (kw.isEmpty) return const [];
    final data = await _client.getData('/x/web-interface/search/type', {
      'search_type': 'video',
      'keyword': audiobookKeyword(kw),
      'page': 1,
    });
    final results = data['result'];
    if (results is! List) return const [];
    final full = <AudioBook>[];
    final short = <AudioBook>[];
    for (final r in results.whereType<Map<String, dynamic>>()) {
      final id = _text(r['bvid']);
      final name = _text(r['title']);
      if (id == null || name == null) continue;
      final duration = parseDuration('${r['duration'] ?? ''}');
      if (duration < minDuration) continue;
      (duration >= fullBookDuration ? full : short).add(
        AudioBook(
          id: id,
          name: name,
          source: sourceId,
          author: _text(r['author']),
          cover: _https(_text(r['pic'])),
          intro: _text(r['description']),
        ),
      );
    }
    return [...full, ...short];
  }

  /// B站 searches all videos, so steer it to audiobooks unless the user
  /// already named an audio format.
  static String audiobookKeyword(String keyword) =>
      RegExp('有声|广播剧|评书|小说剧|相声').hasMatch(keyword) ? keyword : '$keyword 有声书';

  /// Search durations look like `9556:0` (minutes:seconds) or `1:02:03`.
  static Duration parseDuration(String raw) {
    var seconds = 0;
    for (final part in raw.split(':')) {
      final n = int.tryParse(part.trim());
      if (n == null) return Duration.zero;
      seconds = seconds * 60 + n;
    }
    return Duration(seconds: seconds);
  }

  // ---- Book detail + episodes -----------------------------------------------

  @override
  Future<AudioBook> bookDetail(String bookId) async {
    final data = await _client.getData('/x/web-interface/view', {
      'bvid': bookId,
    });
    final name = _text(data['title']) ?? bookId;
    final episodes = _parsePages(data['pages'], name);
    _episodes[bookId] = episodes;
    final owner = data['owner'];
    return AudioBook(
      id: bookId,
      name: name,
      source: sourceId,
      author: owner is Map ? _text(owner['name']) : null,
      cover: _https(_text(data['pic'])),
      intro: _text(data['desc']),
      totalEpisodes: episodes.length,
    );
  }

  @override
  Future<List<AudioEpisode>> episodePage(AudioBook book, int page) async {
    if (page != 1) return const [];
    if (_episodes[book.id] == null) await bookDetail(book.id);
    return _episodes[book.id] ?? const [];
  }

  static List<AudioEpisode> _parsePages(Object? pages, String bookName) {
    if (pages is! List) return const [];
    final out = <AudioEpisode>[];
    for (final p in pages.whereType<Map<String, dynamic>>()) {
      final cid = _text(p['cid']);
      if (cid == null) continue;
      out.add(
        AudioEpisode(
          cid: cid,
          title:
              _text(p['part']) ??
              (pages.length == 1 ? bookName : '第${out.length + 1}集'),
          index: out.length,
        ),
      );
    }
    return out;
  }

  // ---- Audio URL resolution -------------------------------------------------

  @override
  Future<String> resolveAudioUrl(String bookId, String cid) async {
    final data = await _client.getData('/x/player/playurl', {
      'bvid': bookId,
      'cid': cid,
      'fnval': 16,
    });
    final dash = data['dash'];
    final url = pickAudioUrl(dash is Map ? dash['audio'] : null);
    if (url == null) {
      throw const BiliException('该视频没有可单独播放的音频', retryable: false);
    }
    return url;
  }

  @override
  Future<String> resolvePlaybackUrl(String bookId, String cid) =>
      _server.serve(() => resolveAudioUrl(bookId, cid));

  /// Highest-bitrate track, preferring B站's own CDN over its P2P (mcdn)
  /// mirrors, which are slower and less reliable.
  static String? pickAudioUrl(Object? tracks) {
    if (tracks is! List) return null;
    final sorted = tracks.whereType<Map<String, dynamic>>().toList()
      ..sort((a, b) => _bandwidth(b).compareTo(_bandwidth(a)));
    if (sorted.isEmpty) return null;
    final best = sorted.first;
    final backups = best['backupUrl'];
    final urls = [
      best['baseUrl'],
      if (backups is List) ...backups,
    ].whereType<String>().where((u) => u.startsWith('http')).toList();
    if (urls.isEmpty) return null;
    return urls.firstWhere(
      (u) => !Uri.parse(u).host.contains('mcdn'),
      orElse: () => urls.first,
    );
  }

  static int _bandwidth(Map<String, dynamic> track) {
    final b = track['bandwidth'];
    return b is num ? b.toInt() : 0;
  }

  // ---- helpers --------------------------------------------------------------

  /// Search titles carry `<em>` highlights and HTML entities.
  static String? _text(Object? o) {
    final s = (o?.toString() ?? '')
        .replaceAll(RegExp(r'</?em[^>]*>'), '')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&')
        .trim();
    return s.isEmpty ? null : s;
  }

  static String? _https(String? url) {
    if (url == null) return null;
    if (url.startsWith('//')) return 'https:$url';
    if (url.startsWith('http://')) return 'https://${url.substring(7)}';
    return url;
  }
}
