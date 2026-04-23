import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_source.dart';
import 'matching/find_music.dart';
import 'sources/source.dart';
import 'types.dart';

/// Top-level music SDK. Mirrors lx-music-mobile/src/utils/musicSdk/index.js.
///
/// Holds the set of [Source] implementations (keyed by [MusicSource]) and
/// the [MusicUrlProvider] used for play-URL resolution.
///
/// Search aggregation and cross-source matching (findMusic) live here.
class MusicSdk {
  final Map<MusicSource, Source> sources;
  final MusicUrlProvider urlProvider;

  const MusicSdk({required this.sources, required this.urlProvider});

  /// Search **all** configured sources in parallel and return the per-source
  /// results. Single-source failures are dropped (logged elsewhere) so the UI
  /// always gets a partial answer instead of a whole-screen error.
  ///
  /// The SDK does **not** merge / sort / dedupe across sources — that's UI
  /// layer concern (`features/search/`), using Levenshtein similarity.
  Future<List<SearchResult>> searchAll(
    String keyword, {
    int page = 1,
    int perSourceLimit = 30,
    CancelToken? cancel,
  }) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return const [];
    final futures = sources.entries.map(
      (e) => e.value
          .search(trimmed, page: page, limit: perSourceLimit, cancel: cancel)
          .then<SearchResult?>((r) => r)
          .catchError((err, st) {
            if (kDebugMode) {
              debugPrint('[searchAll] ${e.key.code} failed: $err');
            }
            return null;
          }),
    );
    final results = await Future.wait(futures);
    return [
      for (final r in results)
        if (r != null) r,
    ];
  }

  /// Search every source *except* [target]'s source. Used by findMusic to find
  /// the same song on other platforms. Mirrors lx's `searchMusic`
  /// (`src/utils/musicSdk/index.js:61-71`).
  Future<List<SearchResult>> searchOthers(
    MusicInfo target, {
    int perSourceLimit = 25,
    CancelToken? cancel,
  }) async {
    final keyword = '${target.name} ${target.singer}'.trim();
    final futures = <Future<SearchResult?>>[];
    for (final entry in sources.entries) {
      if (entry.key == target.source) continue;
      futures.add(
        entry.value
            .search(keyword, page: 1, limit: perSourceLimit, cancel: cancel)
            .then<SearchResult?>((r) => r)
            .catchError((_) => null),
      );
    }
    final results = await Future.wait(futures);
    return [
      for (final r in results)
        if (r != null) r,
    ];
  }

  /// Cross-source fuzzy match. Returns candidate [MusicInfo]s from other
  /// sources that correspond to the same song as [target], ordered from most
  /// to least likely.
  ///
  /// Mirrors lx's `findMusic` (`src/utils/musicSdk/index.js:73-167`).
  /// See docs/contract.md §6.2 and [findMusicMatches] for the algorithm.
  Future<List<MusicInfo>> findMusic(
    MusicInfo target, {
    CancelToken? cancel,
  }) async {
    final others = await searchOthers(
      target,
      perSourceLimit: 25,
      cancel: cancel,
    );
    return findMusicMatches(target, others);
  }
}
