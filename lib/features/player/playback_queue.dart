import 'dart:math';

import '../../music_sdk/types.dart';

/// Where the queue was constructed from. Controls which UI affordances are
/// available and how next/prev behave. Mirrors the table in ui-spec.md §四.
enum QueueSource { search, playlist, recent }

enum PlaybackMode { sequential, random, singleLoop }

extension PlaybackModeX on PlaybackMode {
  String get code => switch (this) {
    PlaybackMode.sequential => 'sequential',
    PlaybackMode.random => 'random',
    PlaybackMode.singleLoop => 'singleLoop',
  };

  static PlaybackMode? fromCode(String code) {
    for (final m in PlaybackMode.values) {
      if (m.code == code) return m;
    }
    return null;
  }
}

/// Immutable snapshot of the playback queue.
///
/// All transitions return a new instance — this class has zero side effects.
/// The runtime (just_audio + audio_service provider) wraps it and reacts to
/// the changes.
///
/// Invariants:
///   - `items.isNotEmpty` for a constructible queue.
///   - `currentIndex in [0, items.length)`.
///   - `source == QueueSource.search` implies `items.length == 1` and
///     `mode == PlaybackMode.singleLoop`. Enforced in all constructors.
class PlaybackQueue {
  final QueueSource source;
  final List<MusicInfo> items;
  final int currentIndex;
  final PlaybackMode mode;

  const PlaybackQueue._({
    required this.source,
    required this.items,
    required this.currentIndex,
    required this.mode,
  });

  /// Build a single-song search queue. Mode is forced to [PlaybackMode.singleLoop]
  /// per ui-spec (搜索场景强制单曲循环, 上下首禁用).
  factory PlaybackQueue.search(MusicInfo song) => PlaybackQueue._(
    source: QueueSource.search,
    items: [song],
    currentIndex: 0,
    mode: PlaybackMode.singleLoop,
  );

  /// Build a playlist queue. [startIndex] picks the initially-playing song;
  /// [mode] is the user's previously-chosen non-search mode (persisted in
  /// shared_preferences and restored on re-entry).
  factory PlaybackQueue.playlist(
    List<MusicInfo> items, {
    int startIndex = 0,
    PlaybackMode mode = PlaybackMode.sequential,
  }) {
    if (items.isEmpty) {
      throw ArgumentError('playlist queue needs at least one item');
    }
    return PlaybackQueue._(
      source: QueueSource.playlist,
      items: List.unmodifiable(items),
      currentIndex: startIndex.clamp(0, items.length - 1),
      mode: mode,
    );
  }

  factory PlaybackQueue.recent(
    List<MusicInfo> items, {
    int startIndex = 0,
    PlaybackMode mode = PlaybackMode.sequential,
  }) {
    if (items.isEmpty) {
      throw ArgumentError('recent queue needs at least one item');
    }
    return PlaybackQueue._(
      source: QueueSource.recent,
      items: List.unmodifiable(items),
      currentIndex: startIndex.clamp(0, items.length - 1),
      mode: mode,
    );
  }

  MusicInfo get current => items[currentIndex];

  /// True when the UI should expose next/prev buttons.
  ///
  /// Search queues and single-item queues disable both.
  bool get canGoNext => source != QueueSource.search && items.length > 1;
  bool get canGoPrev => canGoNext;

  /// Whether to render the playback-mode switch at all.
  bool get allowsModeSwitch => source != QueueSource.search;

  /// What to play after the current track finishes naturally.
  ///
  /// - sequential: move to next index, wrap at end.
  /// - random:     pick a random index that isn't the current (fall back to
  ///               current when items.length == 1).
  /// - singleLoop: return `this` (runtime should seek back to 0 + play).
  PlaybackQueue advance({Random? random}) {
    if (items.length <= 1) return this;
    switch (mode) {
      case PlaybackMode.sequential:
        return _copy(currentIndex: (currentIndex + 1) % items.length);
      case PlaybackMode.random:
        return _copy(currentIndex: _randomOther(random ?? Random()));
      case PlaybackMode.singleLoop:
        return this;
    }
  }

  /// User-triggered next button. Always advances (mode-aware), except for
  /// singleLoop which falls back to sequential step to match player norms.
  PlaybackQueue next({Random? random}) {
    if (!canGoNext) return this;
    switch (mode) {
      case PlaybackMode.random:
        return _copy(currentIndex: _randomOther(random ?? Random()));
      case PlaybackMode.sequential:
      case PlaybackMode.singleLoop:
        return _copy(currentIndex: (currentIndex + 1) % items.length);
    }
  }

  /// User-triggered prev button. Goes back one step, wraps at 0. Random mode
  /// also steps back sequentially — a proper random-history deck is out of
  /// scope for M4; can be refactored when we add play history.
  PlaybackQueue prev({Random? random}) {
    if (!canGoPrev) return this;
    final next = currentIndex == 0 ? items.length - 1 : currentIndex - 1;
    return _copy(currentIndex: next);
  }

  /// Jump to a specific index (user taps a specific row).
  PlaybackQueue jumpTo(int index) {
    if (index < 0 || index >= items.length) {
      throw RangeError.index(index, items, 'index');
    }
    return _copy(currentIndex: index);
  }

  /// Drop the item at [index]. Returns the new queue, or `null` if the
  /// queue would become empty (the caller should treat that as "clear").
  ///
  /// Index fix-up:
  ///   - removing before [currentIndex] → shift down by one
  ///   - removing after [currentIndex]  → currentIndex stays
  ///   - removing the active item       → the next item slides into the
  ///     same position and keeps playing (wrapping to 0 if it was last)
  PlaybackQueue? removeAt(int index) {
    if (index < 0 || index >= items.length) {
      throw RangeError.index(index, items, 'index');
    }
    if (items.length == 1) return null;
    final next = [...items]..removeAt(index);
    int newCurrent;
    if (index < currentIndex) {
      newCurrent = currentIndex - 1;
    } else if (index > currentIndex) {
      newCurrent = currentIndex;
    } else {
      // Removing the active item — currentIndex now points at the song
      // that slid down. If we removed the last one, wrap to start.
      newCurrent = currentIndex >= next.length ? 0 : currentIndex;
    }
    return PlaybackQueue._(
      source: source,
      items: List.unmodifiable(next),
      currentIndex: newCurrent,
      mode: mode,
    );
  }

  /// Append [song] to the end of the queue and jump to it. Used when the
  /// user taps a search result while something else is already playing —
  /// we don't want to wipe the queue, just slide the new song in and play
  /// it. The queue's [source] and [mode] are preserved.
  PlaybackQueue appendAndJump(MusicInfo song) {
    final next = [...items, song];
    return PlaybackQueue._(
      source: source,
      items: List.unmodifiable(next),
      currentIndex: next.length - 1,
      mode: mode,
    );
  }

  /// Swap the currently-playing item with [replacement].
  ///
  /// Used when [PlayUrlResolver] falls back to a cross-source alternative:
  /// the queue keeps its position/mode/source but the item at currentIndex
  /// now points at the alt so downstream features (getLyric, getPicUrl)
  /// operate on the source that actually worked.
  PlaybackQueue replaceCurrent(MusicInfo replacement) {
    final swapped = List<MusicInfo>.from(items);
    swapped[currentIndex] = replacement;
    return PlaybackQueue._(
      source: source,
      items: List.unmodifiable(swapped),
      currentIndex: currentIndex,
      mode: mode,
    );
  }

  /// Change the playback mode. Search queues ignore mode changes — the UI
  /// spec says the switch isn't even displayed. Return `this` in that case
  /// so callers can blindly forward UI events without gating.
  PlaybackQueue withMode(PlaybackMode newMode) {
    if (source == QueueSource.search) return this;
    if (mode == newMode) return this;
    return _copy(mode: newMode);
  }

  PlaybackQueue _copy({int? currentIndex, PlaybackMode? mode}) => PlaybackQueue._(
    source: source,
    items: items,
    currentIndex: currentIndex ?? this.currentIndex,
    mode: mode ?? this.mode,
  );

  int _randomOther(Random rng) {
    if (items.length <= 1) return currentIndex;
    // Pick uniformly from the n-1 non-current indices.
    final pick = rng.nextInt(items.length - 1);
    return pick < currentIndex ? pick : pick + 1;
  }
}
