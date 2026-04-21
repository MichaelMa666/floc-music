import 'package:dio/dio.dart';

import '../types.dart';

/// One music provider. Mirrors the unified shape of each source's
/// `src/utils/musicSdk/{src}/index.js` in lx-music-mobile.
///
/// Methods that involve network IO accept an optional [CancelToken] for
/// cooperative cancellation (debounce, page exit, etc.).
///
/// Play-URL retrieval is **not** part of this interface — see MusicUrlProvider.
abstract class Source {
  MusicSource get id;
  String get displayName;
  List<Quality> get supportedQualities;

  /// Search songs by keyword.
  ///
  /// Returns an empty list (not throws) when the source yields zero results.
  /// Throws a [SearchException] subclass on error; single-source failures are
  /// caught at the [MusicSdk] layer so one broken source doesn't take others
  /// down.
  Future<SearchResult> search(
    String keyword, {
    int page = 1,
    int limit = 30,
    CancelToken? cancel,
  });

  /// Live search suggestions (the candidate words shown while the user types).
  /// UI layer handles the 200ms debounce + race resolution.
  Future<List<String>> tipSearch(String keyword, {CancelToken? cancel});

  /// Fetch lyrics. Returns [LyricInfo.empty] when the source has nothing.
  Future<LyricInfo> getLyric(MusicInfo info, {CancelToken? cancel});

  /// Fetch the cover-art URL. Prefer [MusicInfoMeta.picUrl] when already set.
  /// Returns null when no cover is available.
  Future<String?> getPicUrl(MusicInfo info, {CancelToken? cancel});
}
