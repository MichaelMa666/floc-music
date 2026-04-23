import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../music_sdk/types.dart';
import 'audio_handler.dart';
import 'playback_queue.dart';
import 'providers.dart';

/// Full-screen player page. Matches ui-spec.md §四.
///
/// Layout:
///   - Top: collapse arrow + source label (search / playlist / recent)
///   - Middle: cover (tap to flip to lyric — M5 will wire that up)
///   - Bottom: title/singer, progress + time, prev/play/next, mode switch
///
/// Gestures:
///   - Vertical drag down → Navigator.pop (collapse)
///   - Horizontal swipe on cover → next/prev (disabled for search queue)
class PlayerPage extends ConsumerStatefulWidget {
  const PlayerPage({super.key});

  @override
  ConsumerState<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends ConsumerState<PlayerPage> {
  bool _showLyric = false;

  @override
  Widget build(BuildContext context) {
    final queueAsync = ref.watch(playbackQueueProvider);
    final queue = queueAsync.valueOrNull;
    if (queue == null) {
      return const Scaffold(
        body: Center(child: Text('没有正在播放的歌曲')),
      );
    }

    final handler = ref.watch(audioHandlerProvider);
    final isPlaying = ref.watch(isPlayingProvider).valueOrNull ?? false;
    final position = ref.watch(playbackPositionProvider).valueOrNull ?? Duration.zero;
    final duration = ref.watch(playbackDurationProvider).valueOrNull ?? queue.current.interval;

    return GestureDetector(
      onVerticalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v > 300) Navigator.of(context).maybePop();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _Header(queue: queue, onCollapse: () => Navigator.of(context).maybePop()),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _showLyric = !_showLyric),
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
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: _showLyric
                        ? const _LyricPlaceholder()
                        : _Cover(info: queue.current),
                  ),
                ),
              ),
              _Controls(
                queue: queue,
                position: position,
                duration: duration,
                isPlaying: isPlaying,
                handler: handler,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final PlaybackQueue queue;
  final VoidCallback onCollapse;
  const _Header({required this.queue, required this.onCollapse});

  @override
  Widget build(BuildContext context) {
    final label = switch (queue.source) {
      QueueSource.search => '搜索',
      QueueSource.playlist => '收藏夹',
      QueueSource.recent => '最近播放',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down),
            onPressed: onCollapse,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  final MusicInfo info;
  const _Cover({required this.info});

  @override
  Widget build(BuildContext context) {
    final url = info.meta.picUrl;
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: url == null || url.isEmpty
            ? Container(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: const Center(
                  child: Icon(Icons.music_note, size: 96),
                ),
              )
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Center(child: Icon(Icons.music_note, size: 96)),
                ),
              ),
      ),
    );
  }
}

class _LyricPlaceholder extends StatelessWidget {
  const _LyricPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '歌词将在 M5 接入',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  final PlaybackQueue queue;
  final Duration position;
  final Duration? duration;
  final bool isPlaying;
  final FlocAudioHandler handler;

  const _Controls({
    required this.queue,
    required this.position,
    required this.duration,
    required this.isPlaying,
    required this.handler,
  });

  @override
  Widget build(BuildContext context) {
    final dur = duration ?? const Duration(seconds: 1);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            queue.current.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            queue.current.singer,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          Slider(
            value: position.inMilliseconds
                .clamp(0, dur.inMilliseconds)
                .toDouble(),
            max: dur.inMilliseconds.toDouble().clamp(1, double.infinity),
            onChanged: (v) => handler.seek(Duration(milliseconds: v.round())),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_format(position), style: Theme.of(context).textTheme.bodySmall),
              Text(_format(dur), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                iconSize: 32,
                icon: const Icon(Icons.skip_previous),
                onPressed: queue.canGoPrev ? handler.skipToPrevious : null,
              ),
              _PlayPauseButton(isPlaying: isPlaying, onTap: () async {
                if (isPlaying) {
                  await handler.pause();
                } else {
                  await handler.play();
                }
              }),
              IconButton(
                iconSize: 32,
                icon: const Icon(Icons.skip_next),
                onPressed: queue.canGoNext ? handler.skipToNext : null,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (queue.allowsModeSwitch)
            Center(
              child: _ModeButton(mode: queue.mode, onChange: handler.setMode),
            ),
        ],
      ),
    );
  }

  String _format(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}

class _PlayPauseButton extends StatelessWidget {
  final bool isPlaying;
  final VoidCallback onTap;
  const _PlayPauseButton({required this.isPlaying, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(40),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).colorScheme.primary,
        ),
        child: Icon(
          isPlaying ? Icons.pause : Icons.play_arrow,
          size: 32,
          color: Theme.of(context).colorScheme.onPrimary,
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final PlaybackMode mode;
  final Future<void> Function(PlaybackMode) onChange;
  const _ModeButton({required this.mode, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final next = switch (mode) {
      PlaybackMode.sequential => PlaybackMode.random,
      PlaybackMode.random => PlaybackMode.singleLoop,
      PlaybackMode.singleLoop => PlaybackMode.sequential,
    };
    final (icon, label) = switch (mode) {
      PlaybackMode.sequential => (Icons.playlist_play, '顺序'),
      PlaybackMode.random => (Icons.shuffle, '随机'),
      PlaybackMode.singleLoop => (Icons.repeat_one, '单曲'),
    };
    return TextButton.icon(
      icon: Icon(icon),
      label: Text(label),
      onPressed: () => onChange(next),
    );
  }
}
