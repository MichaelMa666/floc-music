import '../audiobook_models.dart';
import '../audiobook_source.dart';
import 'ting39_client.dart';

/// High-level ting39 audiobook source: search → book detail → full episode
/// list → playable audio URL. All HTML parsing lives here; [Ting39Client]
/// only deals with the anti-bot guard and cookies.
///
/// Parsing is regex-based on purpose — pulling in an HTML package for four
/// stable, well-known page shapes isn't worth the dependency, and the markup
/// here is hand-written PHP templates that don't move much.
class Ting39Source extends AudiobookSource {
  Ting39Source(this._client);

  final Ting39Client _client;
  String get _base => _client.baseUrl;

  @override
  String get sourceId => 'ting39';

  /// ting39 needs a fresh per-session directory token before paging episodes.
  @override
  bool get needsDirToken => true;

  // ---- Search ---------------------------------------------------------------

  /// Search audiobooks by keyword. Returns lightweight [AudioBook]s (id, name,
  /// cover, intro, author); [dirPath] is filled in later by [bookDetail].
  @override
  Future<List<AudioBook>> search(String keyword) async {
    final kw = keyword.trim();
    if (kw.isEmpty) return const [];
    final url = '$_base/search.html?searchword=${Uri.encodeQueryComponent(kw)}';
    final html = await _client.getHtml(url);
    return _parseSearch(html);
  }

  List<AudioBook> _parseSearch(String html) {
    // The results live in <ul class="list-works"> as a sequence of <li> items.
    final ulStart = html.indexOf('list-works');
    final body = ulStart < 0 ? html : html.substring(ulStart);
    final out = <AudioBook>[];
    final seen = <String>{};
    // Split into per-book chunks at each book link so fields don't bleed across
    // items. Anchor on the title <dt>, then look around it for cover/intro.
    final dtRe = RegExp(
      r'list-book-dt"><a href="/book/(\d+)\.html"[^>]*>([^<]+)</a>',
    );
    for (final m in dtRe.allMatches(body)) {
      final id = m.group(1)!;
      if (!seen.add(id)) continue;
      final name = _clean(m.group(2)!);
      // Search a window around this match for the matching cover + intro.
      final from = (m.start - 600).clamp(0, body.length);
      final to = (m.start + 600).clamp(0, body.length);
      final window = body.substring(from, to);
      final cover = RegExp(
        r'data-original="([^"]+)"',
      ).firstMatch(window)?.group(1);
      final intro = RegExp(
        r'list-book-des">([^<]+)</dd>',
      ).firstMatch(window)?.group(1);
      final author = RegExp(
        r'/boyin/\d+\.html"[^>]*>([^<]+)</a>',
      ).firstMatch(window)?.group(1);
      out.add(
        AudioBook(
          id: id,
          name: name,
          cover: _abs(cover),
          intro: intro == null ? null : _clean(intro),
          author: author == null ? null : _clean(author),
        ),
      );
    }
    return out;
  }

  // ---- Book detail ----------------------------------------------------------

  /// Fetch a book's detail page: fills cover/intro/author and — crucially —
  /// the [AudioBook.dirPath] needed to page the full episode list. The dirPath
  /// is a per-session token, so always refetch rather than trusting a cached
  /// one.
  @override
  Future<AudioBook> bookDetail(String bookId) async {
    final html = await _client.getHtml('$_base/book/$bookId.html');
    final name = _clean(
      RegExp(r'<h1[^>]*>([\s\S]*?)</h1>').firstMatch(html)?.group(1) ?? '',
    );
    final cover = RegExp(
      r'(/public/cover/[^"]+\.(?:jpg|jpeg|png|webp))',
    ).firstMatch(html)?.group(1) ??
        RegExp(r'data-original="([^"]+)"').firstMatch(html)?.group(1);
    final dirPath = RegExp(
      r'''href=["']([^"']*/bookdir/[^"']+)["']\s+class="dirurl"''',
    ).firstMatch(html)?.group(1) ??
        RegExp(r'''(/bookdir/[^"']+\.html)''').firstMatch(html)?.group(1);
    final intro = RegExp(
      r'class="book-des"[^>]*>([\s\S]*?)</div>',
    ).firstMatch(html)?.group(1);
    final author = RegExp(
      r'/boyin/\d+\.html"[^>]*>([^<]+)</a>',
    ).firstMatch(html)?.group(1);
    // Total = the highest 第N集 in the chapter titles (the newest episode's
    // number == the episode count). Lets us window the list without crawling.
    var total = 0;
    for (final m in RegExp(r'第(\d+)集').allMatches(html)) {
      final n = int.tryParse(m.group(1)!) ?? 0;
      if (n > total) total = n;
    }
    return AudioBook(
      id: bookId,
      name: name.isEmpty ? bookId : name,
      cover: _abs(cover),
      intro: intro == null ? null : _stripTags(intro),
      author: author == null ? null : _clean(author),
      dirPath: dirPath,
      totalEpisodes: total > 0 ? total : null,
    );
  }

  // ---- Episode list (windowed / lazy) --------------------------------------

  /// Episodes per chapter-directory page on ting39.
  @override
  int get episodesPerPage => 50;

  /// Fetch a single page of the chapter directory (ascending). Episodes come
  /// back with their *global* [AudioEpisode.index] already set —
  /// `(page-1)*50 + positionOnPage` — so callers can window/merge by index
  /// without crawling the whole book. [book.dirPath] must be a fresh token
  /// (call [bookDetail] first; never reuse a persisted one).
  @override
  Future<List<AudioEpisode>> episodePage(AudioBook book, int page) async {
    final dir = book.dirPath;
    if (dir == null || dir.isEmpty) {
      throw const Ting39Exception('缺少章节目录地址');
    }
    final url = '$_base$dir?page=$page&sort=asc';
    final html = await _client.getHtml(
      url,
      referer: '$_base/book/${book.id}.html',
    );
    final base = (page - 1) * episodesPerPage;
    final out = <AudioEpisode>[];
    final seen = <String>{};
    final matches = RegExp(
      r'''href=['"]/tingshu/\d+/(\d+)\.html['"][^>]*>([^<]+)</a>''',
    ).allMatches(html);
    for (final m in matches) {
      final cid = m.group(1)!;
      if (!seen.add(cid)) continue;
      out.add(
        AudioEpisode(
          cid: cid,
          title: _clean(m.group(2)!),
          index: base + out.length,
        ),
      );
    }
    return out;
  }

  // ---- Audio URL resolution -------------------------------------------------

  /// Resolve the streamable audio URL for [bookId]/[cid].
  ///
  /// Two hops: the episode page embeds a `player.html` iframe whose `site`
  /// param identifies the audio mirror; the iframe then defines the URL via
  /// obfuscated JS string-concatenation that we evaluate ourselves.
  @override
  Future<String> resolveAudioUrl(String bookId, String cid) async {
    final episodeUrl = '$_base/tingshu/$bookId/$cid.html';
    final epHtml = await _client.getHtml(episodeUrl);
    final iframe = RegExp(
      r'player\.html\?nid=(\d+)&cid=(\d+)&site=(\d+)',
    ).firstMatch(epHtml);
    if (iframe == null) {
      throw const Ting39Exception('找不到播放器');
    }
    final playerUrl =
        '$_base/player.html?nid=${iframe.group(1)}&cid=${iframe.group(2)}'
        '&site=${iframe.group(3)}';
    final playerHtml = await _client.getHtml(playerUrl, referer: episodeUrl);
    final audio = _evalPlayerAudioUrl(playerHtml);
    if (audio == null || !audio.startsWith('http')) {
      throw const Ting39Exception('解析音频地址失败');
    }
    return audio;
  }

  /// The player builds the media URL like:
  ///   `mp3: '' + url123 + '.m4a?sign=...'`
  /// where `url123 = 'https://.../abc'`. The site randomizes WHERE it splits
  /// the literal (sometimes a var holds the extension, sometimes the whole
  /// path), so we resolve every `url*`/`murl*` var and then concatenate the
  /// tokens of the `mp3:` expression — literals verbatim, identifiers by value.
  static String? _evalPlayerAudioUrl(String html) {
    final vars = <String, String>{};
    for (final m in RegExp(
      r"""(\bm?url\d+)\s*=\s*'([^']*)'""",
    ).allMatches(html)) {
      vars[m.group(1)!] = m.group(2)!;
    }
    final exprMatch = RegExp(r'mp3:\s*([^\n]+)').firstMatch(html);
    if (exprMatch == null) return null;
    var expr = exprMatch.group(1)!.trim();
    // Trim a trailing comma if the object had more keys after mp3.
    if (expr.endsWith(',')) expr = expr.substring(0, expr.length - 1);

    final buf = StringBuffer();
    final tokenRe = RegExp(r"'([^']*)'|([A-Za-z_]\w+)");
    for (final t in tokenRe.allMatches(expr)) {
      final literal = t.group(1);
      final ident = t.group(2);
      if (literal != null) {
        buf.write(literal);
      } else if (ident != null) {
        buf.write(vars[ident] ?? '');
      }
    }
    final url = buf.toString();
    return url.isEmpty ? null : url;
  }

  // ---- helpers --------------------------------------------------------------

  /// Make a site-relative URL absolute.
  String? _abs(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('http')) return url;
    if (url.startsWith('//')) return 'https:$url';
    return '$_base$url';
  }

  /// Collapse whitespace and trim — page templates are full of newlines/tabs.
  static String _clean(String s) =>
      s.replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _stripTags(String s) =>
      _clean(s.replaceAll(RegExp(r'<[^>]*>'), ''));
}
