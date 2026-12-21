import '../audiobook_models.dart';
import '../audiobook_source.dart';
import 'qtfm_client.dart';

/// 蜻蜓FM (qtfm.cn) audiobook source — on-demand channels ("专辑").
///
/// Ids map directly: [AudioBook.id] is the channel id (e.g. "455732" for
/// www.qtfm.cn/channels/455732) and [AudioEpisode.cid] is the program id.
///
/// Many channels are paid (e.g. 阅文 novels: the first N episodes free, the
/// rest 会员). Paid programs are still listed — so the episode count and
/// numbering match the site — but titled with a [paidPrefix], and resolving
/// one fails with a non-retryable [QtfmException] instead of a broken stream.
class QtfmSource extends AudiobookSource {
  QtfmSource(this._client);

  final QtfmClient _client;

  /// The program list is addressed by a per-channel content `version`
  /// (it changes when the channel is edited). Cached in memory per channel;
  /// refetched on demand if the server rejects a stale one.
  final Map<String, String> _versions = {};

  static const String paidPrefix = '[付费] ';

  @override
  String get sourceId => 'qtfm';

  /// The programs API caps `pagesize` at 100.
  @override
  int get episodesPerPage => 100;

  // ---- Search ---------------------------------------------------------------

  @override
  Future<List<AudioBook>> search(String keyword) async {
    final kw = keyword.trim();
    if (kw.isEmpty) return const [];
    final json = await _client.getJson(
      '${QtfmClient.searchBase}/v3/search?categoryid=0'
      '&k=${Uri.encodeQueryComponent(kw)}'
      '&page=1&pagesize=20&include=channel_ondemand',
    );
    final docs = _map(_map(json['data'])?['data'])?['docs'];
    if (docs is! List) return const [];
    final out = <AudioBook>[];
    for (final d in docs.whereType<Map<String, dynamic>>()) {
      if (d['type'] != 'channel_ondemand') continue;
      final id = (d['id_str'] ?? d['id'])?.toString();
      final title = _str(d['title']);
      if (id == null || id.isEmpty || title == null) continue;
      out.add(
        AudioBook(
          id: id,
          name: title,
          source: sourceId,
          author: _str(d['podcaster']),
          cover: _https(_str(d['cover'])),
          intro: _str(d['description']),
          totalEpisodes: _int(d['program_count']),
        ),
      );
    }
    return out;
  }

  // ---- Book detail ----------------------------------------------------------

  @override
  Future<AudioBook> bookDetail(String bookId) async {
    final data = await _channel(bookId);
    final podcasters = data['podcasters'];
    final author = podcasters is List && podcasters.isNotEmpty
        ? _str(_map(podcasters.first)?['nick_name'])
        : null;
    return AudioBook(
      id: bookId,
      name: _str(data['title']) ?? bookId,
      source: sourceId,
      author: author,
      cover: _https(_str(data['cover'])),
      intro: _str(data['description']),
      totalEpisodes: _int(data['program_count']),
    );
  }

  /// Fetch channel info, remembering its program-list `version`.
  Future<Map<String, dynamic>> _channel(String channelId) async {
    final json = await _client.getJson(
      '${QtfmClient.apiBase}/v3/channel/$channelId?user_id=',
    );
    final data = _map(json['data']);
    if (data == null || data.isEmpty) {
      throw const QtfmException('找不到该专辑', retryable: false);
    }
    final v = _str(data['v']);
    if (v != null) _versions[channelId] = v;
    return data;
  }

  // ---- Episode list ---------------------------------------------------------

  @override
  Future<List<AudioEpisode>> episodePage(AudioBook book, int page) async {
    var version = _versions[book.id];
    if (version == null) {
      await _channel(book.id);
      version = _versions[book.id];
    }
    var json = await _programs(book.id, version, page);
    if (json['errorno'] != 0) {
      // Stale version (errorno 1004) → refresh once and retry.
      await _channel(book.id);
      json = await _programs(book.id, _versions[book.id], page);
    }
    final programs = _map(json['data'])?['programs'];
    if (programs is! List) {
      throw QtfmException('获取节目列表失败：${json['errormsg'] ?? '格式异常'}');
    }
    final base = (page - 1) * episodesPerPage;
    final out = <AudioEpisode>[];
    for (final p in programs.whereType<Map<String, dynamic>>()) {
      final id = p['id']?.toString();
      if (id == null) continue;
      final title = _str(p['title']) ?? '第${base + out.length + 1}集';
      out.add(
        AudioEpisode(
          cid: id,
          title: isPaidProgram(p) ? '$paidPrefix$title' : title,
          index: base + out.length,
        ),
      );
    }
    return out;
  }

  Future<Map<String, dynamic>> _programs(
    String channelId,
    String? version,
    int page,
  ) => _client.getJson(
    '${QtfmClient.apiBase}/channel/$channelId/programs/${version ?? ''}'
    '?curpage=$page&pagesize=$episodesPerPage&order=asc',
  );

  /// A program is paid when it carries a positive `fee` and isn't explicitly
  /// `isfree`. Free channels carry neither field.
  static bool isPaidProgram(Map<String, dynamic> p) {
    if (p['isfree'] == true) return false;
    final fee = p['fee'];
    return fee is num && fee > 0;
  }

  // ---- Audio URL resolution -------------------------------------------------

  @override
  Future<String> resolveAudioUrl(String bookId, String cid) =>
      _client.resolveStream(bookId, cid);

  // ---- helpers --------------------------------------------------------------

  static Map<String, dynamic>? _map(Object? o) =>
      o is Map<String, dynamic> ? o : null;

  static String? _str(Object? o) {
    final s = o?.toString().trim();
    return s == null || s.isEmpty ? null : s;
  }

  static int? _int(Object? o) =>
      o is int ? o : int.tryParse(o?.toString() ?? '');

  /// qtfm hands back `http://` or protocol-relative cover URLs.
  static String? _https(String? url) {
    if (url == null) return null;
    if (url.startsWith('//')) return 'https:$url';
    if (url.startsWith('http://')) return 'https://${url.substring(7)}';
    return url;
  }
}
