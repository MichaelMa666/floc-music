import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/async/debounced_tip_search.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';

/// Current query string. Edited by the search field, consumed by the
/// aggregated-search and tip-suggestion providers.
final searchKeywordProvider = StateProvider<String>((_) => '');

/// Aggregated search across all sources, triggered on submit. Returns a flat
/// list sorted roughly by Levenshtein similarity to the query (cheap and
/// lx-compatible — see docs/contract.md §6.3).
final searchResultsProvider =
    FutureProvider.family<List<MusicInfo>, String>((ref, keyword) async {
  final trimmed = keyword.trim();
  if (trimmed.isEmpty) return const [];
  final sdk = ref.watch(musicSdkProvider);
  final cancel = CancelToken();
  ref.onDispose(() => cancel.cancel('disposed'));
  final bucket = await sdk.searchAll(trimmed, cancel: cancel);
  return [
    for (final sr in bucket) ...sr.list,
  ];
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
    return dedup.toList();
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

final tipSearchControllerProvider =
    StateNotifierProvider.autoDispose<TipSearchController, List<String>>(
  (ref) => TipSearchController(ref),
);
