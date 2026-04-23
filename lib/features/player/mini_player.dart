import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../music_sdk/types.dart';
import 'providers.dart';

/// Bottom-fixed mini-player shown whenever a queue is loaded.
///
/// Matches ui-spec.md §一:
///   - Cover + name + singer + play/pause + hair-line progress
///   - Tap → navigate to full-screen player
///   - Swipe left → next, swipe right → prev (disabled for search queues)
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

    final theme = Theme.of(context);
    return Material(
      elevation: 4,
      color: theme.colorScheme.surfaceContainerHigh,
      child: InkWell(
        onTap: onTap,
        child: GestureDetector(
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
          behavior: HitTestBehavior.opaque,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ProgressHair(position: position, duration: duration),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    _Cover(info: queue.current, size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            queue.current.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            queue.current.singer,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
                      tooltip: isPlaying ? '暂停' : '播放',
                      onPressed: () async {
                        if (isPlaying) {
                          await handler.pause();
                        } else {
                          await handler.play();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressHair extends StatelessWidget {
  final Duration position;
  final Duration? duration;
  const _ProgressHair({required this.position, required this.duration});

  @override
  Widget build(BuildContext context) {
    final total = duration?.inMilliseconds ?? 0;
    final pct = total <= 0
        ? 0.0
        : (position.inMilliseconds / total).clamp(0.0, 1.0).toDouble();
    return LinearProgressIndicator(
      value: pct,
      minHeight: 2,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
    );
  }
}

class _Cover extends StatelessWidget {
  final MusicInfo info;
  final double size;
  const _Cover({required this.info, required this.size});

  @override
  Widget build(BuildContext context) {
    final url = info.meta.picUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: url == null || url.isEmpty
          ? Container(
              width: size,
              height: size,
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Icon(
                Icons.music_note,
                size: size * 0.5,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            )
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: size,
                height: size,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: const Icon(Icons.music_note),
              ),
            ),
    );
  }
}
