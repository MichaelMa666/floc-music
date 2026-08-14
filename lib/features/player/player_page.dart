import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../core/theme/tokens.dart';
import '../../core/toast/floc_toast.dart';
import '../../core/ui/ios_action_sheet.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import '../download/download_indicator.dart';
import '../library/add_to_playlist_sheet.dart';
import '../library/library_providers.dart';
import '../share/share_codec.dart';
import '../shared/song_pic_provider.dart';
import 'audio_handler.dart';
import 'lyric_view.dart';
import 'playback_queue.dart';
import 'providers.dart';

/// Full-screen player page. Matches ui-spec.md §四 + docs/floc-music
/// FullPlayer design (action row below controls).
///
/// Gestures:
///   - Vertical drag down → Navigator.pop (collapse)
///   - Horizontal swipe on cover → next/prev (disabled for search queue)
///   - Tap cover → toggle lyric view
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
        // Make the scaffold transparent so the gradient Container below fills
        // the whole frame (including behind the status bar).
        backgroundColor: Colors.transparent,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.45, 1.0],
              colors: [kPlayerBgTop, kPlayerBgMid, kPlayerBgBottom],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _Header(
                  onCollapse: () => Navigator.of(context).maybePop(),
                  song: queue.current,
                ),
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
                          ? const LyricView()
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
                _ActionRow(queue: queue, handler: handler),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onCollapse;
  final MusicInfo song;
  const _Header({required this.onCollapse, required this.song});

  /// Copies the share 口令 straight to the clipboard — no sheet, just a toast.
  Future<void> _shareSong(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: encodeSongToken(song)));
    if (!context.mounted) return;
    FlocToast.show(context, message: '口令已复制，去粘贴给好友吧');
  }

  @override
  Widget build(BuildContext context) {
    // Design: a 40×5 drag handle at top, then a chevron-down button aligned
    // to the left on the next row. Colors are "semi-transparent black" that
    // look right over the pink gradient.
    const textDim = Color(0x99161718); // rgba(28,28,30,0.6)
    return Column(
      children: [
        const SizedBox(height: 4),
        Container(
          width: 40,
          height: 5,
          decoration: BoxDecoration(
            color: const Color(0x401C1E20), // rgba(28,30,32,0.25)
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              GestureDetector(
                onTap: onCollapse,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.keyboard_arrow_down,
                    size: 26,
                    color: textDim,
                  ),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _shareSong(context),
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.ios_share, size: 23, color: textDim),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Cover extends ConsumerWidget {
  final MusicInfo info;
  const _Cover({required this.info});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(songPicUrlProvider(info)).valueOrNull;
    final mono = info.name.isEmpty ? '' : info.name.characters.first;

    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0x2E281E3C),
              blurRadius: 48,
              offset: const Offset(0, 24),
            ),
            BoxShadow(
              color: const Color(0x1A281E3C),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (url == null || url.isEmpty)
                _MonogramBackground(letter: mono)
              else
                Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _MonogramBackground(letter: mono),
                ),
              // Top-to-bottom gloss overlay for depth.
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.18),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.20),
                      ],
                      stops: const [0, 0.4, 1],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fallback background for covers with no artwork — a gradient derived from
/// the song name's hash, with an oversized serif-italic first character in
/// the center. Matches the docs/floc-music Cover component fallback.
class _MonogramBackground extends StatelessWidget {
  final String letter;
  const _MonogramBackground({required this.letter});

  static const _palettes = <List<Color>>[
    [Color(0xFFFF2D55), Color(0xFFFF9500), Color(0xFFFFCC00)],
    [Color(0xFF0A84FF), Color(0xFF5E5CE6), Color(0xFFBF5AF2)],
    [Color(0xFF34C759), Color(0xFF30D158), Color(0xFFAEE9FD)],
    [Color(0xFFFF375F), Color(0xFFBF5AF2), Color(0xFF5E5CE6)],
    [Color(0xFFFF9F0A), Color(0xFFFF453A), Color(0xFFAF52DE)],
    [Color(0xFF32D74B), Color(0xFF0A84FF), Color(0xFF5E5CE6)],
    [Color(0xFFFFD60A), Color(0xFFFF9F0A), Color(0xFFFF453A)],
    [Color(0xFF64D2FF), Color(0xFF5E5CE6), Color(0xFFBF5AF2)],
  ];

  @override
  Widget build(BuildContext context) {
    final h = letter.isEmpty ? 0 : letter.codeUnitAt(0);
    final palette = _palettes[h % _palettes.length];
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: palette,
            ),
          ),
        ),
        if (letter.isNotEmpty)
          Center(
            child: Text(
              letter,
              style: const TextStyle(
                fontSize: 120,
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
                fontFamily: 'Georgia',
                color: Color(0xEBFFFFFF), // white 0.92
                height: 1,
              ),
            ),
          ),
      ],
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
    const textMain = Color(0xFF1C1C1E);
    const textDim = Color(0x99161718);  // rgba(28,28,30,0.6)
    const textFaint = Color(0x6B161718); // rgba(28,28,30,0.42)

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Title 22pt bold
          Text(
            queue.current.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: textMain,
              letterSpacing: -0.44,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            queue.current.singer,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              color: textDim,
            ),
          ),
          const SizedBox(height: 22),
          // Slim custom progress bar with white-circle thumb
          _SlimProgressBar(
            position: position,
            duration: dur,
            onSeek: handler.seek,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _format(position),
                style: const TextStyle(
                  fontSize: 11,
                  color: textFaint,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                _format(dur),
                style: const TextStyle(
                  fontSize: 11,
                  color: textFaint,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _ControlIcon(
                icon: Icons.skip_previous,
                size: 34,
                onPressed: queue.canGoPrev ? handler.skipToPrevious : null,
              ),
              _PlayPauseButton(
                isPlaying: isPlaying,
                onTap: () async {
                  if (isPlaying) {
                    await handler.pause();
                  } else {
                    await handler.play();
                  }
                },
              ),
              _ControlIcon(
                icon: Icons.skip_next,
                size: 34,
                onPressed: queue.canGoNext ? handler.skipToNext : null,
              ),
            ],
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: kAccent,
          boxShadow: [
            BoxShadow(
              color: kAccent.withValues(alpha: 0.33),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Icon(
          isPlaying ? Icons.pause : Icons.play_arrow,
          size: 34,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _ControlIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final VoidCallback? onPressed;

  const _ControlIcon({
    required this.icon,
    required this.size,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(
          icon,
          size: size,
          color: onPressed == null ? kTextTertiary : kAccent,
        ),
      ),
    );
  }
}

/// Slim 6h progress bar with 14×14 white thumb. Fully-custom so we can
/// drive colors/thickness per design spec; scrubs seek the audio handler on
/// drag end.
class _SlimProgressBar extends StatefulWidget {
  final Duration position;
  final Duration duration;
  final Future<void> Function(Duration) onSeek;

  const _SlimProgressBar({
    required this.position,
    required this.duration,
    required this.onSeek,
  });

  @override
  State<_SlimProgressBar> createState() => _SlimProgressBarState();
}

class _SlimProgressBarState extends State<_SlimProgressBar> {
  double? _draggingFraction;

  @override
  Widget build(BuildContext context) {
    final totalMs = widget.duration.inMilliseconds;
    final liveFraction = totalMs <= 0
        ? 0.0
        : (widget.position.inMilliseconds / totalMs).clamp(0.0, 1.0);
    final fraction = _draggingFraction ?? liveFraction;

    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        void updateFrom(double dx) {
          final f = (dx / width).clamp(0.0, 1.0);
          setState(() => _draggingFraction = f);
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (d) => updateFrom(d.localPosition.dx),
          onHorizontalDragUpdate: (d) => updateFrom(d.localPosition.dx),
          onHorizontalDragEnd: (_) {
            final f = _draggingFraction;
            if (f != null && totalMs > 0) {
              widget.onSeek(Duration(milliseconds: (f * totalMs).round()));
            }
            setState(() => _draggingFraction = null);
          },
          onTapDown: (d) => updateFrom(d.localPosition.dx),
          onTapUp: (_) {
            final f = _draggingFraction;
            if (f != null && totalMs > 0) {
              widget.onSeek(Duration(milliseconds: (f * totalMs).round()));
            }
            setState(() => _draggingFraction = null);
          },
          child: SizedBox(
            height: 14,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: const Color(0x241E2024), // rgba(28,30,36,0.14)
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: fraction,
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: kAccent.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Positioned(
                  left: (width * fraction) - 7,
                  top: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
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

/// Bottom action strip: 模式 · 下载 · 收藏 · 队列. Matches docs/floc-music
/// FullPlayer bottom actions row.
class _ActionRow extends ConsumerWidget {
  final PlaybackQueue queue;
  final FlocAudioHandler handler;
  const _ActionRow({required this.queue, required this.handler});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // "已收藏" = song is in at least one user playlist.
    final containing =
        ref.watch(playlistsContainingProvider(queue.current.id)).valueOrNull;
    final liked = containing != null && containing.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _ModeAction(
            queue: queue,
            onChange: queue.allowsModeSwitch ? handler.setMode : null,
          ),
          _DownloadAction(song: queue.current),
          _ActionItem(
            icon: liked ? Icons.favorite : Icons.favorite_border,
            label: liked ? '已收藏' : '收藏',
            active: liked,
            onTap: () => showAddToPlaylistSheet(context, queue.current),
          ),
          _ActionItem(
            icon: Icons.queue_music_outlined,
            label: '队列',
            onTap: () => _showQueueSheet(context, queue, handler),
          ),
        ],
      ),
    );
  }
}

class _ModeAction extends StatelessWidget {
  final PlaybackQueue queue;
  final Future<void> Function(PlaybackMode)? onChange;
  const _ModeAction({required this.queue, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (queue.mode) {
      PlaybackMode.sequential => (Icons.repeat, '列表'),
      PlaybackMode.random => (Icons.shuffle, '随机'),
      PlaybackMode.singleLoop => (Icons.repeat_one, '单曲'),
    };
    final next = switch (queue.mode) {
      PlaybackMode.sequential => PlaybackMode.random,
      PlaybackMode.random => PlaybackMode.singleLoop,
      PlaybackMode.singleLoop => PlaybackMode.sequential,
    };
    return _ActionItem(
      icon: icon,
      label: label,
      active: onChange != null,
      onTap: onChange == null ? null : () => onChange!(next),
    );
  }
}

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool destructive;
  final VoidCallback? onTap;
  const _ActionItem({
    required this.icon,
    required this.label,
    this.active = false,
    this.destructive = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color color;
    if (destructive) {
      color = kDanger;
    } else if (active) {
      color = kAccent;
    } else if (onTap == null) {
      color = kTextTertiary;
    } else {
      color = kTextSecondary;
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _queueRowMenu(
  BuildContext context,
  FlocAudioHandler handler,
  MusicInfo song,
  int index,
) async {
  final action = await showIOSActionSheet<String>(
    context: context,
    header: SongActionSheetHeader(song: song),
    actions: const [
      IOSActionSheetItem(
        icon: Icons.delete_outline,
        label: '从队列中移除',
        value: 'remove',
        destructive: true,
      ),
    ],
  );
  if (!context.mounted) return;
  if (action == 'remove') {
    await handler.removeAt(index);
    if (!context.mounted) return;
    FlocToast.show(context, message: '已从队列中移除');
  }
}

Future<void> _showQueueSheet(
  BuildContext context,
  PlaybackQueue queue,
  FlocAudioHandler handler,
) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: kBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    isScrollControlled: true,
    builder: (_) {
      return DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 12),
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: kTextTertiary.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
                child: Row(
                  children: [
                    const Text(
                      '播放列表',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: kTextPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${queue.items.length} 首',
                      style: const TextStyle(
                        fontSize: 13,
                        color: kTextSecondary,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () async {
                        final nav = Navigator.of(context);
                        nav.pop(); // close sheet
                        await handler.clearQueue();
                        nav.maybePop(); // close player page
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.delete_outline,
                              size: 16,
                              color: kTextSecondary,
                            ),
                            SizedBox(width: 4),
                            Text(
                              '清空',
                              style: TextStyle(
                                fontSize: 13,
                                color: kTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: queue.items.length,
                  itemBuilder: (context, i) {
                    final song = queue.items[i];
                    final active = i == queue.currentIndex;
                    return InkWell(
                      onTap: () async {
                        Navigator.of(context).pop();
                        await handler.skipToIndex(i);
                      },
                      onLongPress: () => _queueRowMenu(context, handler, song, i),
                      child: Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: kHair, width: 0.5),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    song.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: active
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: active ? kAccent : kTextPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    song.singer,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: kTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (active)
                              const Icon(
                                Icons.graphic_eq,
                                size: 18,
                                color: kAccent,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

/// State-aware "下载" action for the full-player bottom row. Mirrors the
/// list-side [DownloadIndicator] semantics as a label+icon pair:
///   - 未下载   → download_outlined + "下载"    (tap → enqueue)
///   - 排队中   → schedule + "排队中"           (disabled)
///   - 下载中   → tiny progress + "下载中"      (disabled)
///   - 已下载   → download_done + "已下载"       (accent, disabled)
///   - 失败     → error_outline + "重试"        (danger red, tap → enqueue)
class _DownloadAction extends ConsumerWidget {
  final MusicInfo song;
  const _DownloadAction({required this.song});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(downloadStatusStreamProvider(song.id));
    final entry = async.valueOrNull;
    final downloader = ref.read(downloadSchedulerProvider);

    void enqueue() {
      downloader.enqueue(song, Quality.q320k);
      FlocToast.show(context, message: '已加入下载队列');
    }

    if (entry == null) {
      return _ActionItem(
        icon: Icons.file_download_outlined,
        label: '下载',
        onTap: enqueue,
      );
    }
    switch (entry.status) {
      case DownloadStatus.queued:
        return const _ActionItem(
          icon: Icons.schedule,
          label: '排队中',
          onTap: null,
        );
      case DownloadStatus.downloading:
        return _DownloadingActionItem(progress: entry.progress);
      case DownloadStatus.done:
        return const _ActionItem(
          icon: Icons.download_done,
          label: '已下载',
          active: true,
        );
      case DownloadStatus.failed:
        return _ActionItem(
          icon: Icons.error_outline,
          label: '重试',
          onTap: enqueue,
          destructive: true,
        );
    }
  }
}

/// Same geometry as [_ActionItem] but renders a circular progress ring in
/// place of the icon.
class _DownloadingActionItem extends StatelessWidget {
  final double? progress;
  const _DownloadingActionItem({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 2,
              color: kAccent,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '下载中',
            style: TextStyle(fontSize: 12, color: kTextSecondary),
          ),
        ],
      ),
    );
  }
}
