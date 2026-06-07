// Data models for the ting39 audiobook source. Plain immutable value types,
// JSON-serializable so a saved book + its episode list can be cached in the
// local DB and survive site changes.

/// A search hit / saved audiobook. [id] is the ting39 numeric book id as a
/// string (e.g. "4685"); [dirPath] is the obfuscated "查看全部章节" directory
/// path used to page through the full episode list.
class AudioBook {
  final String id;
  final String name;
  final String? author;
  final String? cover;
  final String? intro;

  /// Full-chapter directory path, e.g. `/bookdir/OqIf/cbbhASaaUGugNsDi.html`.
  /// Null until the book detail page has been parsed. NOTE: this is a
  /// per-session token that ting39 rotates — never persist it; refetch the
  /// book page to get a fresh one before paging the episode list.
  final String? dirPath;

  /// Total episode count, parsed from the book page. Used to drive windowed
  /// (lazy) episode loading without crawling every directory page.
  final int? totalEpisodes;

  const AudioBook({
    required this.id,
    required this.name,
    this.author,
    this.cover,
    this.intro,
    this.dirPath,
    this.totalEpisodes,
  });

  AudioBook copyWith({
    String? author,
    String? cover,
    String? intro,
    String? dirPath,
    int? totalEpisodes,
  }) => AudioBook(
    id: id,
    name: name,
    author: author ?? this.author,
    cover: cover ?? this.cover,
    intro: intro ?? this.intro,
    dirPath: dirPath ?? this.dirPath,
    totalEpisodes: totalEpisodes ?? this.totalEpisodes,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'author': author,
    'cover': cover,
    'intro': intro,
    // dirPath deliberately omitted — it expires, so never persisted.
    'totalEpisodes': totalEpisodes,
  };

  factory AudioBook.fromJson(Map<String, dynamic> j) => AudioBook(
    id: j['id'] as String,
    name: j['name'] as String,
    author: j['author'] as String?,
    cover: j['cover'] as String?,
    intro: j['intro'] as String?,
    totalEpisodes: j['totalEpisodes'] as int?,
  );
}

/// One episode of a book. [cid] is the ting39 chapter id (used to build the
/// player URL); [index] is its 0-based position in play order.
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
