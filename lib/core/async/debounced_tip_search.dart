import 'dart:async';

import 'package:dio/dio.dart';

/// Signature the debouncer calls when the typing has settled.
typedef TipFetch = Future<List<String>> Function(
  String keyword, {
  CancelToken? cancel,
});

/// 200ms-debounced, latest-wins wrapper around a tipSearch function.
///
/// Spec (docs/plan.md M3): "防抖 200ms、竞态处理（关键词变更后忽略旧响应）".
///
/// Semantics:
///   - Each call to [query] cancels any in-flight fetch and restarts the timer.
///   - When the timer fires, [onSearch] runs; if another [query] arrives before
///     [onSearch] resolves, the stale response is dropped and [query]'s future
///     completes with `null`.
///   - [onSearch] receives a [CancelToken] that gets cancelled when superseded,
///     so the underlying Dio request aborts instead of wasting bandwidth.
///   - Errors from a *still-current* fetch propagate to the caller. Errors from
///     a superseded fetch (including the cancellation itself) are swallowed.
class DebouncedTipSearch {
  final Duration debounce;
  final TipFetch onSearch;

  Timer? _timer;
  CancelToken? _currentCancel;
  Completer<List<String>?>? _currentCompleter;
  int _generation = 0;
  bool _disposed = false;

  DebouncedTipSearch({
    required this.onSearch,
    this.debounce = const Duration(milliseconds: 200),
  });

  /// Schedule a tip-search for [keyword]. Older pending queries are cancelled.
  ///
  /// Returns the tip list, or `null` if this query was superseded by a newer
  /// [query] call before it completed.
  Future<List<String>?> query(String keyword) {
    if (_disposed) return Future.value(null);

    _timer?.cancel();
    _currentCancel?.cancel('superseded');
    // Older pending query gets a null result (superseded).
    if (_currentCompleter != null && !_currentCompleter!.isCompleted) {
      _currentCompleter!.complete(null);
    }

    final myGen = ++_generation;
    final myCancel = CancelToken();
    _currentCancel = myCancel;

    final completer = Completer<List<String>?>();
    _currentCompleter = completer;

    _timer = Timer(debounce, () async {
      // A later query could have bumped the generation during the debounce
      // window; bail without calling onSearch.
      if (myGen != _generation || _disposed) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      try {
        final tips = await onSearch(keyword, cancel: myCancel);
        if (completer.isCompleted) return;
        if (myGen != _generation || _disposed) {
          completer.complete(null);
        } else {
          completer.complete(tips);
        }
      } catch (e) {
        if (completer.isCompleted) return;
        final superseded = myGen != _generation || _disposed;
        final isCancel = e is DioException && CancelToken.isCancel(e);
        if (superseded || isCancel) {
          completer.complete(null);
        } else {
          completer.completeError(e);
        }
      }
    });

    return completer.future;
  }

  /// Cancel any pending work. Safe to call from State.dispose().
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    _currentCancel?.cancel('disposed');
    // Complete any outstanding future so callers awaiting it don't hang.
    if (_currentCompleter != null && !_currentCompleter!.isCompleted) {
      _currentCompleter!.complete(null);
    }
  }
}
