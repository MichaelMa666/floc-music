// Core types for the music SDK. Mirrors lx-music-mobile/src/types/music.d.ts
// and src/types/common.d.ts. See docs/contract.md for the full specification.

// ---------------------------------------------------------------------------
// Enums
// ---------------------------------------------------------------------------

enum MusicSource { kw, kg, tx, wy, mg }

extension MusicSourceX on MusicSource {
  String get code => name;

  String get displayName => switch (this) {
    MusicSource.kw => '酷我音乐',
    MusicSource.kg => '酷狗音乐',
    MusicSource.tx => 'QQ音乐',
    MusicSource.wy => '网易音乐',
    MusicSource.mg => '咪咕音乐',
  };

  static MusicSource? fromCode(String code) {
    for (final s in MusicSource.values) {
      if (s.code == code) return s;
    }
    return null;
  }
}

enum Quality { q128k, q320k, flac, flac24bit }

extension QualityX on Quality {
  String get code => switch (this) {
    Quality.q128k => '128k',
    Quality.q320k => '320k',
    Quality.flac => 'flac',
    Quality.flac24bit => 'flac24bit',
  };

  static Quality? fromCode(String code) {
    for (final q in Quality.values) {
      if (q.code == code) return q;
    }
    return null;
  }
}

// ---------------------------------------------------------------------------
// Music quality entry (size + optional per-quality hash for kg)
// ---------------------------------------------------------------------------

class MusicQuality {
  final Quality quality;
  final String? formattedSize;
  final String? hash;

  const MusicQuality({
    required this.quality,
    this.formattedSize,
    this.hash,
  });
}

// ---------------------------------------------------------------------------
// MusicInfoMeta (sealed: source-specific fields go here)
// ---------------------------------------------------------------------------

sealed class MusicInfoMeta {
  String get songId;
  String get albumName;
  String? get picUrl;
  List<MusicQuality> get qualities;

  const MusicInfoMeta();
}

/// Common online meta for sources without extra identifiers (kw, wy).
class MusicInfoMetaOnline extends MusicInfoMeta {
  @override
  final String songId;
  @override
  final String albumName;
  @override
  final String? picUrl;
  @override
  final List<MusicQuality> qualities;
  final String? albumId;

  /// `true` when the source has flagged this track as VIP-only / restricted.
  /// Currently only set by wy when the search response's `fee` is non-zero —
  /// in that case the proxy returns a 30s preview instead of the full song,
  /// so the resolver should prefer a cross-source alternative when one
  /// exists.
  final bool vipOnly;

  const MusicInfoMetaOnline({
    required this.songId,
    required this.albumName,
    this.picUrl,
    this.qualities = const [],
    this.albumId,
    this.vipOnly = false,
  });
}

class MusicInfoMetaKg extends MusicInfoMeta {
  @override
  final String songId;
  @override
  final String albumName;
  @override
  final String? picUrl;
  @override
  final List<MusicQuality> qualities;
  final String hash;
  final String? albumId;

  const MusicInfoMetaKg({
    required this.songId,
    required this.albumName,
    required this.hash,
    this.picUrl,
    this.qualities = const [],
    this.albumId,
  });
}

class MusicInfoMetaTx extends MusicInfoMeta {
  @override
  final String songId;
  @override
  final String albumName;
  @override
  final String? picUrl;
  @override
  final List<MusicQuality> qualities;
  final String strMediaMid;
  final int? innerSongId;
  final String? albumMid;
  final String? albumId;

  const MusicInfoMetaTx({
    required this.songId,
    required this.albumName,
    required this.strMediaMid,
    this.innerSongId,
    this.albumMid,
    this.picUrl,
    this.qualities = const [],
    this.albumId,
  });
}

class MusicInfoMetaMg extends MusicInfoMeta {
  @override
  final String songId;
  @override
  final String albumName;
  @override
  final String? picUrl;
  @override
  final List<MusicQuality> qualities;
  final String copyrightId;
  final String? lrcUrl;
  final String? mrcUrl;
  final String? trcUrl;
  final String? albumId;

  const MusicInfoMetaMg({
    required this.songId,
    required this.albumName,
    required this.copyrightId,
    this.lrcUrl,
    this.mrcUrl,
    this.trcUrl,
    this.picUrl,
    this.qualities = const [],
    this.albumId,
  });
}

// ---------------------------------------------------------------------------
// MusicInfo
// ---------------------------------------------------------------------------

class MusicInfo {
  /// Stable UI key / drift PK. Format: "{source.code}_{meta.songId}".
  final String id;
  final String name;
  final String singer;
  final MusicSource source;
  final Duration? interval;
  final MusicInfoMeta meta;

  const MusicInfo({
    required this.id,
    required this.name,
    required this.singer,
    required this.source,
    required this.interval,
    required this.meta,
  });

  /// Build an id consistently from source + meta. Call this from source
  /// search parsers so every MusicInfo has a canonical id.
  static String buildId(MusicSource source, String songId) =>
      '${source.code}_$songId';

  MusicInfo copyWith({
    String? id,
    String? name,
    String? singer,
    MusicSource? source,
    Duration? interval,
    MusicInfoMeta? meta,
  }) => MusicInfo(
    id: id ?? this.id,
    name: name ?? this.name,
    singer: singer ?? this.singer,
    source: source ?? this.source,
    interval: interval ?? this.interval,
    meta: meta ?? this.meta,
  );

  // [id] is "{source}_{songId}" which is stable and unique across sources,
  // so use it as the identity. Riverpod family caches + Set dedup rely on
  // this — two MusicInfo instances with the same id (from two loaders)
  // should hit the same cache bucket.
  @override
  bool operator ==(Object other) => other is MusicInfo && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

// ---------------------------------------------------------------------------
// LyricInfo / MusicUrlInfo
// ---------------------------------------------------------------------------

class LyricInfo {
  final String lyric;
  final String? tlyric;
  final String? rlyric;
  final String? lxlyric;

  const LyricInfo({
    required this.lyric,
    this.tlyric,
    this.rlyric,
    this.lxlyric,
  });

  static const empty = LyricInfo(lyric: '');
}

class MusicUrlInfo {
  final String id;
  final String url;
  final Quality quality;

  const MusicUrlInfo({
    required this.id,
    required this.url,
    required this.quality,
  });
}

// ---------------------------------------------------------------------------
// SearchResult
// ---------------------------------------------------------------------------

class SearchResult {
  final MusicSource source;
  final List<MusicInfo> list;
  final int page;
  final int limit;

  /// Total count across all pages. Use -1 when the source doesn't report it.
  final int total;

  /// ceil(total / limit). -1 when total is -1.
  final int allPage;

  const SearchResult({
    required this.source,
    required this.list,
    required this.page,
    required this.limit,
    required this.total,
    required this.allPage,
  });

  bool get hasMore => allPage == -1 ? list.isNotEmpty : page < allPage;
}

// ---------------------------------------------------------------------------
// Exceptions
// ---------------------------------------------------------------------------

sealed class SearchException implements Exception {
  final MusicSource source;
  final String message;
  const SearchException(this.source, this.message);

  @override
  String toString() => '$runtimeType(${source.code}): $message';
}

class NetworkSearchException extends SearchException {
  final Object? cause;
  const NetworkSearchException(super.source, super.message, {this.cause});
}

class EmptySearchException extends SearchException {
  const EmptySearchException(super.source, [super.message = 'empty result']);
}

class ParseSearchException extends SearchException {
  const ParseSearchException(super.source, super.message);
}

class BlockedSearchException extends SearchException {
  const BlockedSearchException(super.source, [super.message = 'blocked']);
}

sealed class MusicUrlException implements Exception {
  final String message;
  const MusicUrlException(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkUrlException extends MusicUrlException {
  final Object? cause;
  const NetworkUrlException(super.message, {this.cause});
}

class BlockedUrlException extends MusicUrlException {
  const BlockedUrlException([super.message = 'blocked ip']);
}

class UnsupportedQualityException extends MusicUrlException {
  final Quality requested;
  const UnsupportedQualityException(
    this.requested, [
    super.message = 'quality not supported',
  ]);
}

class RateLimitedUrlException extends MusicUrlException {
  const RateLimitedUrlException([super.message = 'too many requests']);
}

class UrlNotFoundException extends MusicUrlException {
  const UrlNotFoundException([super.message = 'url not found']);
}
