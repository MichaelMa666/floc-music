import '../audiobook_models.dart';
import '../audiobook_source.dart';
import 'ting55_client.dart';

/// High-level ting55.com (恋听网) audiobook source.
///
/// ting55 is structurally simpler than ting39: no anti-bot guard and no
/// rotating directory token. A book page (`/book/{id}`) lists every episode
/// inline as `/book/{id}-{n}` links, and each episode number doubles as its
/// [AudioEpisode.cid]. The streamable URL is *not* in the play page — the page
/// carries a per-chapter hash in `<meta name="_c">`, and the player POSTs it to
/// `/nlinka`, which returns a time-limited signed CDN link (`pp.ting55.com`).
/// We replicate that POST here (reverse-engineered from the page's `n3.js`).
///
/// Parsing is regex-based, matching the ting39 source's approach — the markup
/// is a stable hand-written PHP template.
class Ting55Source extends AudiobookSource {
  Ting55Source(this._client);

  final Ting55Client _client;
  String get _base => _client.baseUrl;

  @override
  String get sourceId => 'ting55';

  /// Every episode is listed on the one book page, so a single logical page
  /// holds them all — the sentinel keeps [pageForIndex] pinned to page 1.
  @override
  int get episodesPerPage => 100000;

  // ---- Search ---------------------------------------------------------------

  @override
  Future<List<AudioBook>> search(String keyword) async {
    final kw = keyword.trim();
    if (kw.isEmpty) return const [];
    final url = '$_base/search/${Uri.encodeComponent(kw)}';
    final html = await _client.getHtml(url);
    return _parseSearch(html);
  }

  List<AudioBook> _parseSearch(String html) {
    // Results live in <div class="category-list"><ul><li>…</li></ul>. Anchor on
    // the img link (`href="/book/{id}" title="{clean name}" target="_blank"`)
    // then look in a window after it for cover + 播音 (narrator).
    final start = html.indexOf('category-list');
    final body = start < 0 ? html : html.substring(start);
    final out = <AudioBook>[];
    final seen = <String>{};
    final re = RegExp(
      r'href="/book/(\d+)"\s+title="([^"]+)"\s+target="_blank"',
    );
    for (final m in re.allMatches(body)) {
      final id = m.group(1)!;
      if (!seen.add(id)) continue;
      final name = _clean(m.group(2)!);
      final to = (m.start + 600).clamp(0, body.length);
      final window = body.substring(m.start, to);
      final cover = RegExp(r'src="([^"]+)"').firstMatch(window)?.group(1);
      // 播音 is plain text on search rows (`<p>播音：青雪</p>`).
      final narrator = RegExp(
        r'播音：(?:<a[^>]*>)?([^<]+)',
      ).firstMatch(window)?.group(1);
      out.add(
        AudioBook(
          id: id,
          name: name,
          source: sourceId,
          cover: _abs(cover),
          author: narrator == null ? null : _clean(narrator),
        ),
      );
    }
    return out;
  }

  // ---- Book detail ----------------------------------------------------------

  @override
  Future<AudioBook> bookDetail(String bookId) async {
    final html = await _client.getHtml('$_base/book/$bookId');
    final name = _clean(
      RegExp(r'<h1[^>]*>([\s\S]*?)</h1>').firstMatch(html)?.group(1) ?? '',
    );
    final cover = RegExp(
      r'<div class="bimg"><img[^>]*\bsrc="([^"]+)"',
    ).firstMatch(html)?.group(1);
    // 播音 (narrator) — shown in the UI as 演播 — is preferred over 作者.
    final narrator = RegExp(
      r'播音：(?:<a[^>]*>)?([^<]+)',
    ).firstMatch(html)?.group(1);
    final intro = RegExp(
      r'<div class="intro">([\s\S]*?)</div>',
    ).firstMatch(html)?.group(1);
    // Total = the highest episode number in the `/book/{id}-{n}` playlist links.
    var total = 0;
    for (final m in RegExp('/book/$bookId-(\\d+)').allMatches(html)) {
      final n = int.tryParse(m.group(1)!) ?? 0;
      if (n > total) total = n;
    }
    return AudioBook(
      id: bookId,
      name: name.isEmpty ? bookId : name,
      source: sourceId,
      cover: _abs(cover),
      intro: intro == null ? null : _stripTags(intro),
      author: narrator == null ? null : _clean(narrator),
      totalEpisodes: total > 0 ? total : null,
    );
  }

  // ---- Episode list ---------------------------------------------------------

  @override
  Future<List<AudioEpisode>> episodePage(AudioBook book, int page) async {
    // The whole list is on one page; higher pages have nothing to add.
    if (page > 1) return const [];
    final html = await _client.getHtml('$_base/book/${book.id}');
    return _parseEpisodes(html, book.id);
  }

  List<AudioEpisode> _parseEpisodes(String html, String bookId) {
    // The playlist: <div class="plist"><ul><li><a href="/book/{id}-{n}">t</a>…
    final start = html.indexOf('class="plist"');
    final body = start < 0 ? html : html.substring(start);
    final out = <AudioEpisode>[];
    final seen = <int>{};
    final re = RegExp('href="/book/$bookId-(\\d+)"[^>]*>([^<]*)</a>');
    for (final m in re.allMatches(body)) {
      final n = int.tryParse(m.group(1)!);
      if (n == null || !seen.add(n)) continue;
      final raw = _clean(m.group(2)!);
      // Playlist labels are usually bare numbers ("1"); render them readably.
      final title = RegExp(r'^\d+$').hasMatch(raw) ? '第 $raw 集' : raw;
      out.add(AudioEpisode(cid: '$n', title: title, index: n - 1));
    }
    out.sort((a, b) => a.index.compareTo(b.index));
    return out;
  }

  // ---- Audio URL resolution -------------------------------------------------

  /// Two hops: fetch the play page for its per-chapter `_c` hash, then POST
  /// `/nlinka` (mirroring the page's `n3.js`) to get the signed audio URL.
  /// [cid] is the episode number.
  @override
  Future<String> resolveAudioUrl(String bookId, String cid) async {
    final playUrl = '$_base/book/$bookId-$cid';
    final html = await _client.getHtml(playUrl);
    final c = _meta(html, '_c');
    final l = _meta(html, '_l');
    final isPay = _meta(html, '_p') ?? '0';
    if (c == null || c.isEmpty) {
      throw const Ting55Exception('解析播放页失败');
    }
    final json = await _client.postForm(
      '/nlinka',
      data: {'bookId': bookId, 'isPay': isPay, 'page': cid},
      headers: {'xt': c, if (l != null) 'l': l},
      referer: playUrl,
    );
    if (json['status'] == -1) {
      throw const Ting55Exception('音频地址获取失败（可能为收费章节）');
    }
    // Prefer the pre-signed absolute url (ourl), else the plain url — same
    // precedence n3.js uses.
    final ourl = (json['ourl'] as String?)?.trim() ?? '';
    final url = (json['url'] as String?)?.trim() ?? '';
    final picked = ourl.isNotEmpty ? ourl : url;
    if (picked.isEmpty || !picked.startsWith('http')) {
      throw const Ting55Exception('未获取到音频地址（可能为收费章节）');
    }
    await _client.ensureAudioAvailable(picked);
    return picked;
  }

  static String? _meta(String html, String name) =>
      RegExp('name="$name"\\s+content="([^"]*)"').firstMatch(html)?.group(1);

  // ---- helpers --------------------------------------------------------------

  String? _abs(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('http')) return url;
    if (url.startsWith('//')) return 'https:$url';
    return '$_base$url';
  }

  static String _clean(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _stripTags(String s) =>
      _clean(s.replaceAll(RegExp(r'<[^>]*>'), ''));
}
