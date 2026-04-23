import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/async/debounced_tip_search.dart';
import '../../music_sdk/matching/levenshtein.dart';
import '../../music_sdk/matching/normalize.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';

// Keep the per-source ranking the source API already gives us — those
// engines index their own catalog better than a naive Levenshtein pass on
// our side, and lx-music shows the same native order in its per-source
// tabs. We just round-robin across sources so every source gets surfaced
// in the first screen.

/// Current query string. Edited by the search field, consumed by the
/// aggregated-search and tip-suggestion providers.
final searchKeywordProvider = StateProvider<String>((_) => '');

/// Aggregated search across all sources. Each source's own ranking is
/// preserved; we only interleave round-robin so every source is visible in
/// the first screen.
final searchResultsProvider =
    FutureProvider.family<List<MusicInfo>, String>((ref, keyword) async {
  final trimmed = keyword.trim();
  if (trimmed.isEmpty) return const [];
  final sdk = ref.watch(musicSdkProvider);
  final cancel = CancelToken();
  ref.onDispose(() => cancel.cancel('disposed'));
  final bucket = await sdk.searchAll(trimmed, cancel: cancel);
  if (kDebugMode) {
    final foundCodes = {for (final sr in bucket) sr.source.code};
    final missing = MusicSource.values
        .where((s) => !foundCodes.contains(s.code))
        .map((s) => s.code)
        .toList();
    debugPrint(
      '[searchAll] "$trimmed" → '
      '${bucket.map((sr) => "${sr.source.code}:${sr.list.length}").join(", ")}'
      '${missing.isEmpty ? "" : "  [missing: ${missing.join(",")}]"}',
    );
  }

  final perSource = <List<MusicInfo>>[
    for (final sr in bucket)
      if (sr.list.isNotEmpty) sr.list,
  ];

  final merged = <MusicInfo>[];
  for (var i = 0; perSource.any((l) => i < l.length); i++) {
    for (final list in perSource) {
      if (i < list.length) merged.add(list[i]);
    }
  }
  return merged;
});

/// 200ms-debounced, latest-wins tip search. One tip call per source is
/// aggregated into a single flat list (dedup-by-string). Call [push] from the
/// search field's onChanged.
class TipSearchController extends StateNotifier<List<String>> {
  TipSearchController(this._ref) : super(const []) {
    _debouncer = DebouncedTipSearch(
      debounce: const Duration(milliseconds: 200),
      onSearch: _runAggregated,
    );
  }

  final Ref _ref;
  late final DebouncedTipSearch _debouncer;

  Future<List<String>> _runAggregated(String keyword, {CancelToken? cancel}) async {
    final sdk = _ref.read(musicSdkProvider);
    final results = await Future.wait(
      sdk.sources.values.map((s) async {
        try {
          return await s.tipSearch(keyword, cancel: cancel);
        } catch (_) {
          return const <String>[];
        }
      }),
      eagerError: false,
    );
    final dedup = <String>{};
    for (final list in results) {
      for (final t in list) {
        if (t.trim().isNotEmpty) dedup.add(t);
      }
    }
    final normKw = filterStr(keyword);
    final tips = dedup.toList();
    tips.sort((a, b) {
      final na = filterStr(a);
      final nb = filterStr(b);
      final pa = na.startsWith(normKw) ? 1 : 0;
      final pb = nb.startsWith(normKw) ? 1 : 0;
      if (pa != pb) return pb - pa;
      return similar(normKw, nb).compareTo(similar(normKw, na));
    });
    return tips.length > 20 ? tips.sublist(0, 20) : tips;
  }

  Future<void> push(String keyword) async {
    if (keyword.trim().isEmpty) {
      state = const [];
      return;
    }
    final tips = await _debouncer.query(keyword);
    if (tips != null && mounted) state = tips;
  }

  @override
  void dispose() {
    _debouncer.dispose();
    super.dispose();
  }
}

/// Note: intentionally *not* autoDispose. When the user submits a query the
/// tips view is replaced by results and would normally dispose the provider;
/// but re-focusing the search field should still show the same suggestions
/// immediately instead of waiting 200ms for a fresh debounce.
final tipSearchControllerProvider =
    StateNotifierProvider<TipSearchController, List<String>>(
  (ref) => TipSearchController(ref),
);
