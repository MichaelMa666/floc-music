import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../core/theme/tokens.dart';
import '../../core/toast/floc_toast.dart';
import 'audio_book_player.dart';
import 'audio_providers.dart';
import 'audiobook_models.dart';

/// Full-screen 有声 player. Independent of the music player — its own controls,
/// episode picker and speed toggle. Reads the [AudioBookPlayer] streams.
class AudioPlayerPage extends ConsumerWidget {
  const AudioPlayerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(audioNowPlayingProvider).valueOrNull;
    if (now == null) {
      // Nothing loaded (e.g. stopped while page was open) — just pop.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Navigator.of(context).canPop()) Navigator.of(context).pop();
      });
      return const Scaffold(backgroundColor: kPlayerBgBottom);
    }
    final player = ref.read(audioBookPlayerProvider);
    final episode = now.episode;

    return Scaffold(
      backgroundColor: kPlayerBgBottom,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [kPlayerBgTop, kPlayerBgMid, kPlayerBgBottom],
            stops: [0, 0.45, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _TopBar(title: now.book.name, onRefresh: player.reload),
              const Spacer(),
              _Cover(cover: now.book.cover),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  episode.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: kTextPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                now.total > 0
                    ? '第 ${now.index + 1} / ${now.total} 集'
                    : '第 ${now.index + 1} 集',
                style: const TextStyle(fontSize: 13, color: kTextSecondary),
              ),
              if (now.resolving && now.status != null) ...[
                const SizedBox(height: 10),
                Text(
                  now.status!,
                  style: const TextStyle(fontSize: 13, color: kTextSecondary),
                ),
              ],
              if (now.error != null) ...[
                const SizedBox(height: 10),
                Text(
                  now.error!,
                  style: const TextStyle(fontSize: 13, color: kDanger),
                ),
                const SizedBox(height: 2),
                TextButton.icon(
                  onPressed: player.reload,
                  icon: const Icon(Icons.refresh, size: 18, color: kAccent),
                  label: const Text(
                    '重试',
                    style: TextStyle(fontSize: 14, color: kAccent),
                  ),
                ),
              ],
              const Spacer(),
              const _ProgressBar(),
              const SizedBox(height: 8),
              _Controls(now: now, player: player),
              const SizedBox(height: 12),
              _BottomActions(now: now, player: player),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final VoidCallback onRefresh;
  const _TopBar({required this.title, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down, size: 30),
            color: kTextPrimary,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: kTextPrimary,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, size: 24),
            color: kTextPrimary,
            tooltip: '刷新当前集',
            onPressed: () {
              FlocToast.show(context, message: '正在刷新当前集', icon: Icons.refresh);
              onRefresh();
            },
          ),
        ],
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  final String? cover;
  const _Cover({required this.cover});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size.width * 0.62;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: size,
        height: size,
        child: cover == null || cover!.isEmpty
            ? Container(
                color: kChipBg,
                child: const Icon(
                  Icons.menu_book,
                  size: 64,
                  color: kTextTertiary,
                ),
              )
            : Image.network(
                cover!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: kChipBg,
                  child: const Icon(
                    Icons.menu_book,
                    size: 64,
                    color: kTextTertiary,
                  ),
                ),
              ),
      ),
    );
  }
}

class _ProgressBar extends ConsumerWidget {
  const _ProgressBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position =
        ref.watch(audioPositionProvider).valueOrNull ?? Duration.zero;
    final duration = ref.watch(audioDurationProvider).valueOrNull;
    final player = ref.read(audioBookPlayerProvider);
    final total = duration ?? Duration.zero;
    final maxMs = total.inMilliseconds.toDouble();
    final value = maxMs <= 0
        ? 0.0
        : position.inMilliseconds.clamp(0, total.inMilliseconds).toDouble();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: kAccent,
              inactiveTrackColor: kHair,
              thumbColor: kAccent,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              min: 0,
              max: maxMs <= 0 ? 1 : maxMs,
              value: maxMs <= 0 ? 0 : value,
              onChanged: maxMs <= 0
                  ? null
                  : (v) => player.seek(Duration(milliseconds: v.round())),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_fmt(position), style: _timeStyle),
                Text(_fmt(total), style: _timeStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _timeStyle = TextStyle(fontSize: 12, color: kTextSecondary);
}

class _Controls extends ConsumerWidget {
  final AudioBookNowPlaying now;
  final AudioBookPlayer player;
  const _Controls({required this.now, required this.player});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(audioPlayingProvider).valueOrNull ?? false;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CircleIcon(
          icon: Icons.skip_previous,
          size: 38,
          enabled: now.hasPrev,
          onTap: player.previous,
        ),
        const SizedBox(width: 28),
        GestureDetector(
          onTap: player.togglePlay,
          child: Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: kAccent,
              shape: BoxShape.circle,
            ),
            child: now.resolving
                ? const Padding(
                    padding: EdgeInsets.all(22),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : Icon(
                    playing ? Icons.pause : Icons.play_arrow,
                    size: 40,
                    color: Colors.white,
                  ),
          ),
        ),
        const SizedBox(width: 28),
        _CircleIcon(
          icon: Icons.skip_next,
          size: 38,
          enabled: now.hasNext,
          onTap: player.next,
        ),
      ],
    );
  }
}

class _CircleIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final bool enabled;
  final VoidCallback onTap;
  const _CircleIcon({
    required this.icon,
    required this.size,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Icon(
        icon,
        size: size,
        color: enabled ? kTextPrimary : kTextTertiary,
      ),
    );
  }
}

class _BottomActions extends ConsumerWidget {
  final AudioBookNowPlaying now;
  final AudioBookPlayer player;
  const _BottomActions({required this.now, required this.player});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remaining = ref.watch(audioSleepRemainingProvider).valueOrNull;
    final timerActive = remaining != null;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        TextButton.icon(
          onPressed: () => _showSleepTimer(context, player),
          icon: Icon(
            Icons.bedtime_outlined,
            size: 18,
            color: timerActive ? kAccent : kTextSecondary,
          ),
          label: Text(
            timerActive ? _fmt(remaining) : '定时',
            style: TextStyle(
              color: timerActive ? kAccent : kTextSecondary,
              fontSize: 14,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: () => _showSkipSettings(context, player),
          icon: const Icon(Icons.content_cut, size: 18, color: kTextSecondary),
          label: const Text(
            '掐头去尾',
            style: TextStyle(color: kTextSecondary, fontSize: 14),
          ),
        ),
        TextButton.icon(
          onPressed: () => _showEpisodes(context, player),
          icon: const Icon(Icons.list, size: 20, color: kTextSecondary),
          label: const Text(
            '选集',
            style: TextStyle(color: kTextSecondary, fontSize: 14),
          ),
        ),
      ],
    );
  }
}

Future<void> _cacheEpisodes(
  BuildContext context,
  WidgetRef ref,
  AudioBookNowPlaying now,
) async {
  FlocToast.show(
    context,
    message: '开始缓存当前集及后续剧集',
    icon: Icons.download_for_offline_outlined,
  );
  final count = await ref
      .read(audioCacheManagerProvider)
      .cacheNext(
        now.book,
        startIndex: now.index,
        totalEpisodes: now.total,
        known: now.known,
      );
  if (!context.mounted) return;
  FlocToast.show(
    context,
    message: count > 0 ? '已缓存 $count 集，可离线播放' : '没有新增缓存',
    icon: count > 0 ? Icons.offline_pin : Icons.info_outline,
  );
}

void _showEpisodes(BuildContext context, AudioBookPlayer player) {
  showModalBottomSheet(
    context: context,
    backgroundColor: kBg,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => _EpisodeSheet(player: player),
  );
}

/// 选集 sheet. Watches the player so the windowed episode list grows live as
/// pages load (scroll to the bottom to fetch the next page).
class _EpisodeSheet extends ConsumerWidget {
  final AudioBookPlayer player;
  const _EpisodeSheet({required this.player});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(audioNowPlayingProvider).valueOrNull;
    if (now == null) return const SizedBox.shrink();
    final cacheEntries =
        ref.watch(audioBookCacheProvider(now.book.key)).valueOrNull ??
        const <AudioEpisodeCacheEntry>[];
    final cacheByCid = {
      for (final entry in cacheEntries) entry.episode.cid: entry,
    };
    final caching = ref.watch(audioBookCachingProvider(now.book.key));
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, controller) {
        final known = now.known;
        return NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.pixels >= n.metrics.maxScrollExtent - 120 &&
                now.canLoadMoreTail) {
              player.loadMoreEpisodes();
            }
            return false;
          },
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: kTextTertiary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Row(
                  children: [
                    const Text(
                      '选集',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: kTextPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '共 ${now.total} 集',
                      style: const TextStyle(
                        fontSize: 13,
                        color: kTextSecondary,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: caching
                          ? () => ref
                                .read(audioCacheManagerProvider)
                                .cancel(now.book.key)
                          : () => _cacheEpisodes(context, ref, now),
                      icon: caching
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.download_for_offline_outlined,
                              size: 18,
                            ),
                      label: Text(caching ? '停止缓存' : '缓存后10集'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 0.5, color: kHair),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  itemCount: known.length + (now.canLoadMoreTail ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i >= known.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      );
                    }
                    final ep = known[i];
                    final active = ep.index == now.index;
                    final cached = cacheByCid[ep.cid];
                    return ListTile(
                      dense: true,
                      title: Text(
                        ep.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          color: active ? kAccent : kTextPrimary,
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (active)
                            const Icon(
                              Icons.volume_up,
                              size: 18,
                              color: kAccent,
                            ),
                          if (active) const SizedBox(width: 8),
                          _EpisodeCacheAction(
                            entry: cached,
                            onDownload: caching
                                ? null
                                : () => _cacheSingleEpisode(
                                    context,
                                    ref,
                                    now,
                                    ep,
                                  ),
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        player.goto(ep.index);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EpisodeCacheAction extends StatelessWidget {
  final AudioEpisodeCacheEntry? entry;
  final VoidCallback? onDownload;

  const _EpisodeCacheAction({required this.entry, required this.onDownload});

  @override
  Widget build(BuildContext context) {
    final status = entry?.status;
    if (status == AudioCacheStatus.done) {
      return const Tooltip(
        message: '已缓存',
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Icon(Icons.offline_pin, size: 20, color: kAccent),
        ),
      );
    }
    if (status == AudioCacheStatus.queued ||
        status == AudioCacheStatus.downloading) {
      final total = entry?.totalBytes ?? 0;
      final bytes = entry?.bytes ?? 0;
      final progress = total > 0 ? (bytes / total).clamp(0.0, 1.0) : null;
      return Padding(
        padding: const EdgeInsets.all(13),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(value: progress, strokeWidth: 2),
        ),
      );
    }
    return IconButton(
      tooltip: status == AudioCacheStatus.failed ? '重新缓存' : '缓存本集',
      onPressed: onDownload,
      icon: Icon(
        status == AudioCacheStatus.failed
            ? Icons.refresh_rounded
            : Icons.download_for_offline_outlined,
        size: 21,
        color: onDownload == null ? kTextTertiary : kTextSecondary,
      ),
    );
  }
}

Future<void> _cacheSingleEpisode(
  BuildContext context,
  WidgetRef ref,
  AudioBookNowPlaying now,
  AudioEpisode episode,
) async {
  FlocToast.show(
    context,
    message: '开始缓存「${episode.title}」',
    icon: Icons.download_for_offline_outlined,
  );
  final cached = await ref
      .read(audioCacheManagerProvider)
      .cacheEpisode(now.book, episode);
  if (!context.mounted) return;
  FlocToast.show(
    context,
    message: cached ? '「${episode.title}」已缓存' : '缓存未完成，请稍后重试',
    icon: cached ? Icons.offline_pin : Icons.info_outline,
  );
}

void _showSleepTimer(BuildContext context, AudioBookPlayer player) {
  showModalBottomSheet(
    context: context,
    backgroundColor: kBg,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => _SleepTimerSheet(player: player),
  );
}

/// 定时关闭 — pick a preset or type a custom number of minutes; playback pauses
/// when it elapses. 关闭定时 cancels any running timer.
class _SleepTimerSheet extends ConsumerStatefulWidget {
  final AudioBookPlayer player;
  const _SleepTimerSheet({required this.player});

  @override
  ConsumerState<_SleepTimerSheet> createState() => _SleepTimerSheetState();
}

class _SleepTimerSheetState extends ConsumerState<_SleepTimerSheet> {
  static const _presets = [15, 30, 45, 60, 90];
  final _custom = TextEditingController();

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  void _set(int minutes) {
    if (minutes <= 0) return;
    widget.player.setSleepTimer(Duration(minutes: minutes));
    Navigator.of(context).maybePop();
  }

  void _cancel() {
    widget.player.setSleepTimer(null);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = ref.watch(audioSleepRemainingProvider).valueOrNull;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: kTextTertiary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Row(
                children: [
                  const Text(
                    '定时关闭',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: kTextPrimary,
                    ),
                  ),
                  const Spacer(),
                  if (remaining != null)
                    Text(
                      '剩余 ${_fmt(remaining)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: kAccent,
                      ),
                    ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '到时间自动暂停播放',
                  style: TextStyle(fontSize: 12, color: kTextSecondary),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final m in _presets)
                    _PresetChip(label: '$m 分钟', onTap: () => _set(m)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  const Text(
                    '自定义',
                    style: TextStyle(fontSize: 15, color: kTextPrimary),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 80,
                    height: 36,
                    child: TextField(
                      controller: _custom,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: kAccent,
                      ),
                      cursorColor: kAccent,
                      decoration: InputDecoration(
                        hintText: '分钟',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: kTextTertiary,
                        ),
                        isDense: true,
                        filled: true,
                        fillColor: kChipBg,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (v) => _set(int.tryParse(v) ?? 0),
                    ),
                  ),
                  const SizedBox(width: 10),
                  TextButton(
                    onPressed: () => _set(int.tryParse(_custom.text) ?? 0),
                    child: const Text(
                      '确定',
                      style: TextStyle(color: kAccent, fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 0.5, color: kHair),
            InkWell(
              onTap: _cancel,
              child: const SizedBox(
                height: 52,
                child: Center(
                  child: Text(
                    '关闭定时',
                    style: TextStyle(
                      fontSize: 15,
                      color: kDanger,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PresetChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: kChipBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 14, color: kTextPrimary),
        ),
      ),
    );
  }
}

void _showSkipSettings(BuildContext context, AudioBookPlayer player) {
  showModalBottomSheet(
    context: context,
    backgroundColor: kBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => _SkipSettingsSheet(player: player),
  );
}

/// 掐头去尾 settings — adjust how much is skipped off each episode's start
/// (片头) and end (片尾). Applies to all audiobooks; persisted.
class _SkipSettingsSheet extends StatefulWidget {
  final AudioBookPlayer player;
  const _SkipSettingsSheet({required this.player});

  @override
  State<_SkipSettingsSheet> createState() => _SkipSettingsSheetState();
}

class _SkipSettingsSheetState extends State<_SkipSettingsSheet> {
  static const _maxSeconds = 3600;
  late final TextEditingController _introC;
  late final TextEditingController _outroC;

  @override
  void initState() {
    super.initState();
    _introC = TextEditingController(
      text: '${widget.player.skipIntro.inSeconds}',
    );
    _outroC = TextEditingController(
      text: '${widget.player.skipOutro.inSeconds}',
    );
  }

  @override
  void dispose() {
    _introC.dispose();
    _outroC.dispose();
    super.dispose();
  }

  int _parse(String v) => (int.tryParse(v.trim()) ?? 0).clamp(0, _maxSeconds);

  void _applyIntro(String v) =>
      widget.player.setSkipIntro(Duration(seconds: _parse(v)));
  void _applyOutro(String v) =>
      widget.player.setSkipOutro(Duration(seconds: _parse(v)));

  /// Rewrite the field to its clamped value once editing finishes (so an
  /// empty/over-max entry settles to a real number).
  void _normalize(TextEditingController c) {
    final s = '${_parse(c.text)}';
    if (c.text != s) c.text = s;
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: kTextTertiary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '掐头去尾',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: kTextPrimary,
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '跳过每集开头/结尾的独白，结尾到点自动进下一集（填 0 关闭）',
                  style: TextStyle(fontSize: 12, color: kTextSecondary),
                ),
              ),
            ),
            _InputRow(
              label: '片头',
              controller: _introC,
              onChanged: _applyIntro,
              onEditingComplete: () => _normalize(_introC),
            ),
            const Divider(height: 0.5, color: kHair, indent: 20, endIndent: 20),
            _InputRow(
              label: '片尾',
              controller: _outroC,
              onChanged: _applyOutro,
              onEditingComplete: () => _normalize(_outroC),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _InputRow extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onEditingComplete;
  const _InputRow({
    required this.label,
    required this.controller,
    required this.onChanged,
    required this.onEditingComplete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 15, color: kTextPrimary),
          ),
          const Spacer(),
          SizedBox(
            width: 72,
            height: 36,
            child: TextField(
              controller: controller,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: kAccent,
              ),
              cursorColor: kAccent,
              onChanged: onChanged,
              onEditingComplete: onEditingComplete,
              onTapOutside: (_) => onEditingComplete(),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: kChipBg,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            '秒',
            style: TextStyle(fontSize: 14, color: kTextSecondary),
          ),
        ],
      ),
    );
  }
}

/// Guarded push of the player page — prevents stacking duplicate player
/// screens when an episode is double-tapped while its audio resolves.
bool _playerRouteOpen = false;
Future<void> openAudioPlayerPage(BuildContext context) async {
  if (_playerRouteOpen) return;
  _playerRouteOpen = true;
  try {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AudioPlayerPage()));
  } finally {
    _playerRouteOpen = false;
  }
}

String _fmt(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  String two(int n) => n.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}
