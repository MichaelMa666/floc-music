import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/lrc/lrc_parser.dart';
import '../../core/theme/tokens.dart';
import '../../music_sdk/types.dart';
import '../shared/song_pic_provider.dart';
import 'lyric_view.dart';
import 'providers.dart';

/// Bottom-fixed mini-player. Matches docs/floc-music MiniPlayer:
///   - 64pt tall, near-white translucent band with top hair line
///   - Row 1: title · artist inline
///   - Row 2: pill progress bar; if lyric available, current line overlays
///            the bar prefixed by a sparkle icon
///   - Right: prev / play·pause / next (accent). Swap play-pause with spinner
///            during loading/buffering
///   - Tap → full-screen player
///   - Horizontal swipe: next / prev (disabled for single-song search queues)
class MiniPlayer extends ConsumerWidget {
  final VoidCallback onTap;
  const MiniPlayer({required this.onTap, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queueAsync = ref.watch(playbackQueueProvider);
    final queue = queueAsync.valueOrNull;
    if (queue == null) return const SizedBox.shrink();

    final handler = ref.watch(audioHandlerProvider);
    final isPlaying = ref.watch(isPlayingProvider).valueOrNull ?? false;
    final position = ref.watch(playbackPositionProvider).valueOrNull ?? Duration.zero;
    final duration =
        ref.watch(playbackDurationProvider).valueOrNull ?? queue.current.interval;
    final processing = ref.watch(playbackStateProvider).valueOrNull?.processingState;
    final isBuffering = processing == AudioProcessingState.loading ||
        processing == AudioProcessingState.buffering;

    final lyricLines = ref.watch(currentLyricLinesProvider);
    final activeLyric = _currentLyricText(lyricLines, position);

    final totalMs = duration?.inMilliseconds ?? 0;
    final pct = totalMs <= 0
        ? 0.0
        : (position.inMilliseconds / totalMs).clamp(0.0, 1.0).toDouble();

    return Material(
      color: kGlassBg,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 64,
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: kHair, width: 0.5)),
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: queue.canGoNext
                ? (details) async {
                    final v = details.primaryVelocity ?? 0;
                    if (v < -200) {
                      await handler.skipToNext();
                    } else if (v > 200) {
                      await handler.skipToPrevious();
                    }
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  _Cover(info: queue.current, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _TitleRow(
                          title: queue.current.name,
                          artist: isBuffering ? '缓冲中…' : queue.current.singer,
                        ),
                        const SizedBox(height: 6),
                        _ProgressBar(pct: pct, lyric: activeLyric),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _Controls(
                    handler: handler,
                    isPlaying: isPlaying,
                    isBuffering: isBuffering,
                    canNavigate: queue.canGoNext,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _currentLyricText(List<LrcLine> lines, Duration position) {
    if (lines.isEmpty) return null;
    final idx = currentLrcIndex(lines, position);
    if (idx < 0) return null;
    final text = lines[idx].text.trim();
    return text.isEmpty ? null : text;
  }
}

class _TitleRow extends StatelessWidget {
  final String title;
  final String artist;
  const _TitleRow({required this.title, required this.artist});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(
          flex: 3,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: kTextPrimary,
              letterSpacing: -0.14,
            ),
          ),
        ),
        const SizedBox(width: 6),
        const Text('·', style: TextStyle(fontSize: 12, color: kTextSecondary)),
        const SizedBox(width: 6),
        Flexible(
          flex: 2,
          child: Text(
            artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: kTextSecondary),
          ),
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double pct;
  final String? lyric;
  const _ProgressBar({required this.pct, required this.lyric});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        return ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            width: w,
            height: 14,
            child: Stack(
              children: [
                Container(color: kHair.withValues(alpha: 0.6)),
                Container(
                  width: w * pct,
                  color: kAccent.withValues(alpha: 0.55),
                ),
                if (lyric != null)
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_awesome,
                            size: 11,
                            color: kAccent,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              lyric!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: kTextPrimary,
                                height: 1.0,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Controls extends StatelessWidget {
  final dynamic handler;
  final bool isPlaying;
  final bool isBuffering;
  final bool canNavigate;
  const _Controls({
    required this.handler,
    required this.isPlaying,
    required this.isBuffering,
    required this.canNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _IconBtn(
          icon: Icons.skip_previous,
          size: 22,
          onPressed: canNavigate ? () => handler.skipToPrevious() : null,
        ),
        const SizedBox(width: 14),
        SizedBox(
          width: 26,
          height: 26,
          child: isBuffering
              ? const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: kAccent,
                )
              : _IconBtn(
                  icon: isPlaying ? Icons.pause : Icons.play_arrow,
                  size: 26,
                  onPressed: () async {
                    if (isPlaying) {
                      await handler.pause();
                    } else {
                      await handler.play();
                    }
                  },
                ),
        ),
        const SizedBox(width: 14),
        _IconBtn(
          icon: Icons.skip_next,
          size: 22,
          onPressed: canNavigate ? () => handler.skipToNext() : null,
        ),
      ],
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final double size;
  final VoidCallback? onPressed;
  const _IconBtn({
    required this.icon,
    required this.size,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: Icon(
        icon,
        size: size,
        color: onPressed == null ? kTextTertiary : kAccent,
      ),
    );
  }
}

class _Cover extends ConsumerWidget {
  final MusicInfo info;
  final double size;
  const _Cover({required this.info, required this.size});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(songPicUrlProvider(info)).valueOrNull;
    final placeholder = Container(
      width: size,
      height: size,
      color: kChipBg,
      child: const Icon(Icons.music_note, color: kTextTertiary),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: url == null || url.isEmpty
          ? placeholder
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}
