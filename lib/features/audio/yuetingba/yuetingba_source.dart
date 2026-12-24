import '../audiobook_models.dart';
import '../audiobook_source.dart';
import 'yuetingba_client.dart';

/// 悦听吧 (www.yuetingba.cn) audiobook source.
///
/// Ids are the site's GUIDs: [AudioBook.id] is the book id from
/// `/book/detail/{bookId}/0` and [AudioEpisode.cid] is the episode ("ting")
/// id from `/book/ting/{tingId}`. Search and detail are scraped from HTML;
/// the episode list and audio URLs use the JSON API (see [YuetingbaClient]).
class YuetingbaSource extends AudiobookSource {
  YuetingbaSource(this._client);

  final YuetingbaClient _client;

  @override
  String get sourceId => 'yuetingba';

  /// The catalog API accepts any `take`; 200 matches the site's own pages.
  @override
  int get episodesPerPage => 200;

  // ---- Search ---------------------------------------------------------------

  @override
  Future<List<AudioBook>> search(String keyword) async {
    final kw = keyword.trim();
    if (kw.isEmpty) return const [];
    final html = await _client.getHtml(
      '${YuetingbaClient.base}/search'
      '?name=${Uri.encodeQueryComponent(kw)}&type=1',
    );
    return parseSearch(html);
  }

  /// Parse the result list of `/search?…&type=1`.
  static List<AudioBook> parseSearch(String html) {
    final out = <AudioBook>[];
    final seen = <String>{};
    final items = html.split('section-box-list-item"').skip(1);
    for (final item in items) {
      final id = RegExp(
        r'href="/book/detail/([0-9a-fA-F-]{36})/',
      ).firstMatch(item)?.group(1);
      if (id == null || !seen.add(id)) continue;
      final name = _text(
        RegExp(
          r'box-list-item-text-title"><a[^>]*>([\s\S]*?)</a>',
        ).firstMatch(item)?.group(1),
      );
      if (name == null) continue;
      final cover = RegExp(
        r'box-list-item-img"[\s\S]*?<img src="([^"]+)"',
      ).firstMatch(item)?.group(1);
      final author = RegExp(
        r'lnr-user"[\s\S]*?<span title="([^"]*)"',
      ).firstMatch(item)?.group(1);
      final speaker = RegExp(
        r'lnr-mic"[\s\S]*?<span title="([^"]*)"',
      ).firstMatch(item)?.group(1);
      final intro = RegExp(
        r'box-list-item-text-intro[^"]*">([\s\S]*?)</div>',
      ).firstMatch(item)?.group(1);
      out.add(
        AudioBook(
          id: id,
          name: name,
          source: 'yuetingba',
          author: _credit(_text(author), _text(speaker)),
          cover: _absolute(cover),
          intro: _text(intro),
        ),
      );
    }
    return out;
  }

  // ---- Book detail ----------------------------------------------------------

  @override
  Future<AudioBook> bookDetail(String bookId) async {
    final html = await _client.getHtml(
      '${YuetingbaClient.base}/book/detail/$bookId/0',
    );
    return parseDetail(bookId, html);
  }

  static AudioBook parseDetail(String bookId, String html) {
    final name =
        _text(
          RegExp(
            r'class="book-detail-title">([\s\S]*?)</h1>',
          ).firstMatch(html)?.group(1),
        ) ??
        _text(RegExp(r'<title>([^<-]+)有声小说').firstMatch(html)?.group(1)) ??
        bookId;
    final cover = RegExp(
      r'books-detail-img">\s*<img src="([^"]+)"',
    ).firstMatch(html)?.group(1);
    final author = RegExp(
      r'作\s*者：</span>\s*<span class="text-desc-content">([\s\S]*?)</span>',
    ).firstMatch(html)?.group(1);
    final speaker = RegExp(
      r'演\s*播：</span>\s*<span class="text-desc-content">([\s\S]*?)</div>',
    ).firstMatch(html)?.group(1);
    final total = RegExp(
      r'集\s*数：</span>\s*<span class="text-desc-content">\s*(\d+)',
    ).firstMatch(html)?.group(1);
    final intro = RegExp(
      r'内容简介：</h4></div>\s*<div class="col-md-12 text-desc-content">([\s\S]*?)</div>',
    ).firstMatch(html)?.group(1);
    return AudioBook(
      id: bookId,
      name: name,
      source: 'yuetingba',
      author: _credit(_text(author), _text(speaker)),
      cover: _absolute(cover),
      intro: _text(intro),
      totalEpisodes: int.tryParse(total ?? ''),
    );
  }

  // ---- Episode list ---------------------------------------------------------

  @override
  Future<List<AudioEpisode>> episodePage(AudioBook book, int page) async {
    final skip = (page - 1) * episodesPerPage;
    final json = await _client.getJson(
      '${YuetingbaClient.base}/api/app/docs-listen/ting-catalog/'
      '${Uri.encodeComponent(book.id)}?skip=$skip&take=$episodesPerPage',
    );
    final items = json['items'];
    if (items is! List) throw const YuetingbaException('获取章节列表失败');
    final out = <AudioEpisode>[];
    for (final it in items.whereType<Map<String, dynamic>>()) {
      final id = it['id']?.toString();
      if (id == null || id.isEmpty) continue;
      final index = skip + out.length;
      out.add(
        AudioEpisode(
          cid: id,
          title: _text(it['title']?.toString()) ?? '第${index + 1}集',
          index: index,
        ),
      );
    }
    return out;
  }

  // ---- Audio URL resolution -------------------------------------------------

  @override
  Future<String> resolveAudioUrl(String bookId, String cid) =>
      _client.audioUrl(cid);

  // ---- helpers --------------------------------------------------------------

  /// "作者 · 演播", whichever are present.
  static String? _credit(String? author, String? speaker) {
    final parts = [author, speaker]
        .whereType<String>()
        .map((s) => s.replaceAll(RegExp(r'\s+'), ' '))
        .toList();
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static String? _absolute(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('//')) return 'http:$url';
    if (url.startsWith('/')) return '${YuetingbaClient.base}$url';
    return url;
  }

  /// Strip tags, decode the few entities the site emits, collapse whitespace.
  static String? _text(String? s) {
    if (s == null) return null;
    final t = s
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'[ \t\r\f\v]+'), ' ')
        .replaceAll(RegExp(r'\s*\n\s*'), '\n')
        .trim();
    return t.isEmpty ? null : t;
  }
}
