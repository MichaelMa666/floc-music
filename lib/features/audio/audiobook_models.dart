// Shared data models for the 有声 (audiobook) feature. Plain immutable value
// types, JSON-serializable so a saved book + its episode list can be cached in
// the local DB and survive site changes. Source-agnostic: every audiobook
// source (ting39, ting55, …) produces these same types.

/// A search hit / saved audiobook.
///
/// [id] is the source's own numeric book id as a string (e.g. "4685" on ting39,
/// "30" on ting55). Because those id spaces overlap across sources, never key
/// storage or player identity on [id] alone — use [key], which folds in
/// [source]. [dirPath] is ting39's obfuscated "查看全部章节" directory token; it
/// is null (and unused) for sources that list episodes directly.
class AudioBook {
  final String id;
  final String name;

  /// Which source this book came from ('ting39' | 'ting55' | 'qtfm' |
  /// 'yuetingba'). Defaults to 'ting39' so bookmarks saved before
  /// multi-source support decode correctly.
  final String source;

  final String? author;
  final String? cover;
  final String? intro;

  /// Full-chapter directory path, e.g. `/bookdir/OqIf/cbbhASaaUGugNsDi.html`
  /// (ting39 only). NOTE: this is a per-session token that ting39 rotates —
  /// never persist it; refetch the book page to get a fresh one before paging.
  final String? dirPath;

  /// Total episode count, parsed from the book page. Used to drive windowed
  /// (lazy) episode loading without crawling every directory page.
  final int? totalEpisodes;

  const AudioBook({
    required this.id,
    required this.name,
    this.source = 'ting39',
    this.author,
    this.cover,
    this.intro,
    this.dirPath,
    this.totalEpisodes,
  });

  /// Source-qualified stable key — the value used as the DB bookmark key and
  /// for player identity, so ting39/#30 and ting55/#30 never collide.
  String get key => '${source}_$id';

  /// Short human label for the originating site (shown on search rows so
  /// duplicate books across sources are distinguishable).
  String get sourceLabel {
    switch (source) {
      case 'ting55':
        return '恋听';
      case 'ting39':
        return '听书';
      case 'qtfm':
        return '蜻蜓';
      case 'yuetingba':
        return '悦听';
      default:
        return source;
    }
  }

  AudioBook copyWith({
    String? author,
    String? cover,
    String? intro,
    String? dirPath,
    int? totalEpisodes,
  }) => AudioBook(
    id: id,
    name: name,
    source: source,
    author: author ?? this.author,
    cover: cover ?? this.cover,
    intro: intro ?? this.intro,
    dirPath: dirPath ?? this.dirPath,
    totalEpisodes: totalEpisodes ?? this.totalEpisodes,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'source': source,
    'author': author,
    'cover': cover,
    'intro': intro,
    // dirPath deliberately omitted — it expires, so never persisted.
    'totalEpisodes': totalEpisodes,
  };

  factory AudioBook.fromJson(Map<String, dynamic> j) => AudioBook(
    id: j['id'] as String,
    name: j['name'] as String,
    source: j['source'] as String? ?? 'ting39',
    author: j['author'] as String?,
    cover: j['cover'] as String?,
    intro: j['intro'] as String?,
    totalEpisodes: j['totalEpisodes'] as int?,
  );
}

/// One episode of a book. [cid] is the source's chapter id used to build the
/// play/resolve URL (a chapter id on ting39, the episode number on ting55);
/// [index] is its 0-based position in play order.
class AudioEpisode {
  final String cid;
  final String title;
  final int index;

  const AudioEpisode({
    required this.cid,
    required this.title,
    required this.index,
  });

  Map<String, dynamic> toJson() => {'cid': cid, 'title': title, 'index': index};

  factory AudioEpisode.fromJson(Map<String, dynamic> j) => AudioEpisode(
    cid: j['cid'] as String,
    title: j['title'] as String,
    index: j['index'] as int,
  );
}
