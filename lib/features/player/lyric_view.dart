import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/lrc/lrc_parser.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import 'providers.dart';

/// Lyric for the currently-playing song. Resolution order:
///   1. the song's native source (primary)
///   2. findMusic fallback — same song on another platform's catalog
///
/// Some sources (kw especially) can 403 their mobile lyric endpoint for
/// certain tracks; the cross-source fallback keeps the player useful.
final currentLyricProvider =
    FutureProvider.autoDispose<LyricInfo>((ref) async {
  final queueAsync = ref.watch(playbackQueueProvider);
  final queue = queueAsync.valueOrNull;
  if (queue == null) return LyricInfo.empty;
  final song = queue.current;
  final sdk = ref.watch(musicSdkProvider);
  final source = sdk.sources[song.source];
  if (source == null) return LyricInfo.empty;

  try {
    final direct = await source.getLyric(song);
    if (direct.lyric.trim().isNotEmpty) return direct;
  } catch (_) {}

  try {
    final alts = await sdk.findMusic(song);
    for (final alt in alts) {
      final altSrc = sdk.sources[alt.source];
      if (altSrc == null) continue;
      try {
        final lr = await altSrc.getLyric(alt);
        if (lr.lyric.trim().isNotEmpty) return lr;
      } catch (_) {}
    }
  } catch (_) {}

  return LyricInfo.empty;
});

/// Parsed lyric lines for the current song. Recomputed only when the lyric
/// itself changes, not on every position tick.
final currentLyricLinesProvider = Provider.autoDispose<List<LrcLine>>((ref) {
  final lyricAsync = ref.watch(currentLyricProvider);
  final info = lyricAsync.valueOrNull;
  if (info == null || info.lyric.trim().isEmpty) return const [];
  return parseLrc(info.lyric);
});

/// Per-line highlighted lyric view. Auto-scrolls the current line to the
/// vertical center; respects user scroll gestures for a short grace window
/// before resuming auto-follow. Matches ui-spec.md §四 歌词显示.
class LyricView extends ConsumerStatefulWidget {
  const LyricView({super.key});

  @override
  ConsumerState<LyricView> createState() => _LyricViewState();
}

class _LyricViewState extends ConsumerState<LyricView> {
  static const double _lineHeight = 32;
  static const Duration _userScrollGrace = Duration(seconds: 3);

  final ScrollController _scroll = ScrollController();
  DateTime? _lastUserScrollAt;
  int _lastAutoScrolledIndex = -1;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    // The NotificationListener below tags which scrolls are user-driven;
    // this listener only records that a scroll happened at all (so the
    // _userIsScrolling grace window applies to fling continuations too).
    _lastUserScrollAt ??= DateTime.now();
  }

  bool _handleScrollNotification(ScrollNotification n) {
    if (n is UserScrollNotification) {
      _lastUserScrollAt = DateTime.now();
    }
    return false;
  }

  bool get _userIsScrolling {
    final t = _lastUserScrollAt;
    if (t == null) return false;
    return DateTime.now().difference(t) < _userScrollGrace;
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lyricAsync = ref.watch(currentLyricProvider);
    final position =
        ref.watch(playbackPositionProvider).valueOrNull ?? Duration.zero;

    return lyricAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('歌词获取失败：$e')),
      data: (info) {
        if (info.lyric.trim().isEmpty) {
          return const Center(child: Text('暂无歌词'));
        }
        final lines = parseLrc(info.lyric);
        final activeIndex = currentLrcIndex(lines, position);
        _scheduleAutoScroll(activeIndex);
        return LayoutBuilder(
          builder: (context, constraints) {
            final topPad = constraints.maxHeight / 2;
            return NotificationListener<ScrollNotification>(
              onNotification: _handleScrollNotification,
              child: ListView.builder(
                controller: _scroll,
                padding: EdgeInsets.symmetric(vertical: topPad - _lineHeight / 2),
                itemCount: lines.length,
                itemExtent: _lineHeight,
                  itemBuilder: (context, i) {
                  final active = i == activeIndex;
                  return Center(
                    child: Text(
                      lines[i].text.isEmpty ? '…' : lines[i].text,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: active ? 18 : 15,
                        fontWeight:
                            active ? FontWeight.w600 : FontWeight.w400,
                        color: active
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  void _scheduleAutoScroll(int index) {
    if (index < 0 || index == _lastAutoScrolledIndex) return;
    if (_userIsScrolling) return;
    _lastAutoScrolledIndex = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final target = index * _lineHeight;
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }
}
