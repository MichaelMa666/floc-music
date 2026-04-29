import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../core/theme/tokens.dart';
import '../../core/toast/floc_toast.dart';
import '../../core/ui/ios_action_sheet.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import '../library/add_to_playlist_sheet.dart';
import '../library/library_providers.dart';
import '../library/playlist_detail_page.dart';
import '../player/playback_queue.dart';
import '../player/providers.dart';
import '../shared/song_row.dart';
import 'search_providers.dart';

/// Search home — iOS-style pill input + settings icon on the right.
/// When idle (no query, no submitted result) the search page also surfaces
/// the user's library (最近播放 + 已下载 + 收藏夹) inline; the dedicated 我的
/// page is gone, so this is the single home for both search and library
/// entry points.
class SearchPage extends ConsumerStatefulWidget {
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenPlayer;
  const SearchPage({
    required this.onOpenSettings,
    required this.onOpenPlayer,
    super.key,
  });

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String? _submitted;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChanged);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Re-focusing the input while we're showing submitted results should drop
  /// back to the suggestions view (same keyword), so the user can refine
  /// without having to clear first.
  void _onFocusChanged() {
    if (!_focus.hasFocus) return;
    if (_submitted == null) return;
    setState(() => _submitted = null);
  }

  void _onChanged(String value) {
    ref.read(searchKeywordProvider.notifier).state = value;
    ref.read(tipSearchControllerProvider.notifier).push(value);
  }

  void _onSubmit(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    setState(() => _submitted = trimmed);
    ref.read(searchHistoryDaoProvider).record(trimmed);
    _focus.unfocus();
  }

  void _clear() {
    _controller.clear();
    _onChanged('');
    setState(() => _submitted = null);
  }

  @override
  Widget build(BuildContext context) {
    final tips = ref.watch(tipSearchControllerProvider);
    final submitted = _submitted;
    final hasText = _controller.text.isNotEmpty;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          decoration: const BoxDecoration(
            color: kBg,
            border: Border(bottom: BorderSide(color: kHair, width: 0.5)),
          ),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    style: const TextStyle(
                      fontSize: 15,
                      color: kTextPrimary,
                    ),
                    cursorColor: kAccent,
                    cursorWidth: 1.5,
                    decoration: InputDecoration(
                      hintText: '搜索歌曲、歌手',
                      hintStyle: const TextStyle(
                        color: kTextSecondary,
                        fontSize: 15,
                      ),
                      prefixIcon: const Padding(
                        padding: EdgeInsets.only(left: 10, right: 6),
                        child: Icon(
                          Icons.search,
                          size: 17,
                          color: kTextSecondary,
                        ),
                      ),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 0,
                        minHeight: 0,
                      ),
                      suffixIcon: hasText
                          ? Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: GestureDetector(
                                onTap: _clear,
                                child: Container(
                                  width: 17,
                                  height: 17,
                                  decoration: const BoxDecoration(
                                    color: kTextTertiary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    size: 12,
                                    color: kBg,
                                  ),
                                ),
                              ),
                            )
                          : null,
                      suffixIconConstraints: const BoxConstraints(
                        minWidth: 0,
                        minHeight: 0,
                      ),
                      filled: true,
                      fillColor: kChipBg,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (v) {
                      setState(() {}); // refresh suffix
                      _onChanged(v);
                    },
                    onSubmitted: _onSubmit,
                    textInputAction: TextInputAction.search,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _CircleButton(
                icon: Icons.settings_outlined,
                onTap: widget.onOpenSettings,
              ),
            ],
          ),
        ),
        Expanded(
          child: submitted == null
              ? (hasText
                    ? _Tips(tips: tips, onPick: (tip) {
                        _controller.text = tip;
                        _onSubmit(tip);
                      })
                    : _LibraryHome(onOpenPlayer: widget.onOpenPlayer))
              : _Results(keyword: submitted),
        ),
      ],
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kChipBg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 22, color: kTextSecondary),
        ),
      ),
    );
  }
}

/// Idle-state library view: 最近播放 strip + 收藏夹 list + 已下载 list.
/// Lives inline in the search page now that the standalone 我的 page has
/// been folded away.
///
/// Stateful so it can paginate the 已下载 list on scroll-to-bottom — that
/// section is potentially the longest, and rendering hundreds of rows up
/// front is wasteful when the user typically only needs the recent few.
class _LibraryHome extends ConsumerStatefulWidget {
  final VoidCallback onOpenPlayer;
  const _LibraryHome({required this.onOpenPlayer});

  @override
  ConsumerState<_LibraryHome> createState() => _LibraryHomeState();
}

class _LibraryHomeState extends ConsumerState<_LibraryHome> {
  /// First-page size and scroll-trigger increment for the 已下载 list.
  static const int _downloadsPageSize = 10;
  int _visibleDownloads = _downloadsPageSize;

  bool _onScroll(ScrollNotification n) {
    // Fire on any scroll update — bumping the count is cheap (just a
    // setState on a handful of slivers); no need to debounce.
    if (n is! ScrollUpdateNotification) return false;
    final m = n.metrics;
    if (m.pixels < m.maxScrollExtent - 80) return false;
    final total =
        ref.read(downloadedSongsStreamProvider).valueOrNull?.length ?? 0;
    if (_visibleDownloads >= total) return false;
    setState(() {
      _visibleDownloads = (_visibleDownloads + _downloadsPageSize)
          .clamp(0, total);
    });
    return false;
  }

  Future<void> _openPlaylist(BuildContext context, PlaylistData list) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlaylistDetailPage(
          playlistId: list.id,
          initialName: list.name,
          onOpenPlayer: widget.onOpenPlayer,
        ),
      ),
    );
  }

  Future<void> _createPlaylist() async {
    final name = await askPlaylistName(context, title: '新建收藏夹');
    if (name == null || name.trim().isEmpty) return;
    await ref.read(playlistDaoProvider).create(name);
  }

  Future<void> _playlistMenu(PlaylistData list) async {
    final action = await showIOSActionSheet<String>(
      context: context,
      header: ActionSheetHeader(
        icon: Icons.folder_outlined,
        title: list.name,
        subtitle: '收藏夹',
      ),
      actions: const [
        IOSActionSheetItem(
          icon: Icons.edit_outlined,
          label: '重命名',
          value: 'rename',
        ),
        IOSActionSheetItem(
          icon: Icons.delete_outline,
          label: '删除',
          value: 'delete',
          destructive: true,
        ),
      ],
    );
    if (!mounted) return;
    if (action == 'rename') {
      final name = await askPlaylistName(
        context,
        title: '重命名收藏夹',
        initial: list.name,
      );
      if (name != null && name.trim().isNotEmpty) {
        await ref.read(playlistDaoProvider).rename(list.id, name);
      }
    } else if (action == 'delete') {
      await ref.read(playlistDaoProvider).delete_(list.id);
      if (!mounted) return;
      FlocToast.show(context, message: '已删除"${list.name}"');
    }
  }

  void _playPlaylist(List<PlaylistEntry> songs) {
    if (songs.isEmpty) return;
    final infos = songs.map((e) => e.info).toList(growable: false);
    // Fire-and-forget: queue 广播是同步的,await 只会拖到 URL 解析完成,
    // 让 onOpenPlayer 滞后 1-2s,造成"第一次点没反应 + 暂停时又弹一次"。
    ref.read(audioHandlerProvider).loadQueue(PlaybackQueue.playlist(infos));
    widget.onOpenPlayer();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _RecentRow(onOpenPlayer: widget.onOpenPlayer),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 8, 10),
              child: Row(
                children: [
                  const Text(
                    '收藏夹',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: kTextPrimary,
                      letterSpacing: -0.17,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.add, color: kAccent),
                    tooltip: '新建收藏夹',
                    onPressed: _createPlaylist,
                  ),
                ],
              ),
            ),
          ),
          Consumer(
            builder: (context, ref, _) {
              final async = ref.watch(playlistsStreamProvider);
              return async.when(
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('加载失败：$e'),
                  ),
                ),
                data: (all) {
                  if (all.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('还没有收藏夹，点右上角新建一个'),
                        ),
                      ),
                    );
                  }
                  return SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        final list = all[i];
                        return _PlaylistRow(
                          list: list,
                          onTap: () => _openPlaylist(context, list),
                          onLongPress: () => _playlistMenu(list),
                          onPlay: _playPlaylist,
                        );
                      },
                      childCount: all.length,
                    ),
                  );
                },
              );
            },
          ),
          SliverToBoxAdapter(
            child: _DownloadedSection(visibleCount: _visibleDownloads),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

class _RecentRow extends ConsumerWidget {
  final VoidCallback onOpenPlayer;
  const _RecentRow({required this.onOpenPlayer});

  Future<void> _recentMenu(
    BuildContext context,
    WidgetRef ref,
    MusicInfo info,
  ) async {
    final action = await showIOSActionSheet<String>(
      context: context,
      header: SongActionSheetHeader(song: info),
      actions: const [
        IOSActionSheetItem(
          icon: Icons.playlist_add,
          label: '加入收藏夹',
          value: 'add',
        ),
        IOSActionSheetItem(
          icon: Icons.delete_outline,
          label: '从最近播放移除',
          value: 'remove',
          destructive: true,
        ),
      ],
    );
    if (!context.mounted) return;
    if (action == 'add') {
      await showAddToPlaylistSheet(context, info);
    } else if (action == 'remove') {
      await ref.read(recentPlayedDaoProvider).remove(info.id);
      if (!context.mounted) return;
      FlocToast.show(context, message: '已从最近播放移除');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(recentPlayedStreamProvider);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 10, 20, 10),
            child: Text(
              '最近播放',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: kTextPrimary,
                letterSpacing: -0.17,
              ),
            ),
          ),
          SizedBox(
            height: 144,
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('加载失败：$e')),
              data: (entries) {
                if (entries.isEmpty) {
                  return const Center(
                    child: Text(
                      '还没有播放记录',
                      style: TextStyle(color: kTextSecondary),
                    ),
                  );
                }
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final info = entries[i].info;
                    return _RecentCard(
                      info: info,
                      onTap: () async {
                        // DB 读取很快(几十毫秒),保持 await。
                        // 但不要 await loadQueue 的 URL 解析——见 playlist_detail
                        // 同款修复:同步广播 queue 后立刻打开 player。
                        final all = await ref
                            .read(recentPlayedDaoProvider)
                            .listRecent();
                        if (!context.mounted) return;
                        final list = [for (final e in all) e.info];
                        final idx = list.indexWhere((m) => m.id == info.id);
                        ref.read(audioHandlerProvider).loadQueue(
                              PlaybackQueue.recent(
                                list,
                                startIndex: idx < 0 ? 0 : idx,
                                mode: ref.read(modePreferencesProvider).load(),
                              ),
                            );
                        onOpenPlayer();
                      },
                      onLongPress: () => _recentMenu(context, ref, info),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  final MusicInfo info;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  const _RecentCard({
    required this.info,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final url = info.meta.picUrl;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 92,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: url == null || url.isEmpty
                  ? Container(
                      width: 92,
                      height: 92,
                      color: kChipBg,
                      child: const Icon(
                        Icons.music_note,
                        size: 30,
                        color: kTextTertiary,
                      ),
                    )
                  : Image.network(
                      url,
                      width: 92,
                      height: 92,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 92,
                        height: 92,
                        color: kChipBg,
                        child: const Icon(
                          Icons.music_note,
                          size: 30,
                          color: kTextTertiary,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            Text(
              info.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: kTextPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              info.singer,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: kTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 已下载 section — shows completed downloads, newest-first. Hidden entirely
/// when the user has no downloads, so it doesn't clutter the idle state for
/// fresh installs. Tap a row to play the downloads list as a queue starting
/// at that song; long-press opens an action sheet (add to playlist / delete).
class _DownloadedSection extends ConsumerWidget {
  /// How many of [downloadedSongsStreamProvider]'s entries to render. The
  /// parent [_LibraryHome] bumps this on scroll-to-bottom (paginated render
  /// rather than paginated DB read — sqlite already has them all).
  final int visibleCount;
  const _DownloadedSection({required this.visibleCount});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    MusicInfo info,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('删除下载'),
        content: Text('将删除"${info.name}"的本地文件,确认?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(cacheManagerProvider).clearOne(info.id);
    if (!context.mounted) return;
    FlocToast.show(context, message: '已删除下载');
  }

  Future<void> _menu(
    BuildContext context,
    WidgetRef ref,
    MusicInfo info,
  ) async {
    final action = await showIOSActionSheet<String>(
      context: context,
      header: SongActionSheetHeader(song: info),
      actions: const [
        IOSActionSheetItem(
          icon: Icons.playlist_add,
          label: '加入收藏夹',
          value: 'add',
        ),
        IOSActionSheetItem(
          icon: Icons.delete_outline,
          label: '删除下载',
          value: 'delete',
          destructive: true,
        ),
      ],
    );
    if (!context.mounted) return;
    if (action == 'add') {
      await showAddToPlaylistSheet(context, info);
    } else if (action == 'delete') {
      await _confirmDelete(context, ref, info);
    }
  }

  void _play(WidgetRef ref, List<MusicInfo> all, int index) {
    if (all.isEmpty) return;
    final mode = ref.read(modePreferencesProvider).load();
    // 已下载列表的语义是"快速试听",所以这里只触发播放、让底部 mini player
    // 接管反馈,不主动 push PlayerPage。用户想看大屏自己点 mini player。
    ref.read(audioHandlerProvider).loadQueue(
          PlaybackQueue.playlist(all, startIndex: index, mode: mode),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(downloadedSongsStreamProvider);
    final entries = async.valueOrNull ?? const <DownloadEntry>[];
    if (entries.isEmpty) return const SizedBox.shrink();
    final shownCount = visibleCount.clamp(0, entries.length);
    // Build the queue from the same shown slice — playing past the visible
    // window would surprise the user; if they want more, they scroll down
    // to surface more rows first, then tap.
    final infos = [for (var i = 0; i < shownCount; i++) entries[i].info];
    final hasMore = shownCount < entries.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                '已下载',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: kTextPrimary,
                  letterSpacing: -0.17,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${entries.length}',
                style: const TextStyle(
                  fontSize: 13,
                  color: kTextSecondary,
                ),
              ),
            ],
          ),
        ),
        for (var i = 0; i < shownCount; i++) ...[
          if (i > 0) const SongRowDivider(),
          SongRow(
            info: entries[i].info,
            showDownloadIndicator: false,
            onTap: () => _play(ref, infos, i),
            onLongPress: () => _menu(context, ref, entries[i].info),
          ),
        ],
        if (hasMore)
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Text(
              '上划加载更多',
              style: TextStyle(fontSize: 12, color: kTextTertiary),
            ),
          ),
      ],
    );
  }
}

/// 收藏夹行 — 72h, 56×56 cover placeholder, title + "N 首歌曲" subtitle,
/// right-side circular accent-border play button. Matches docs/floc-music
/// MyScreen playlist item.
class _PlaylistRow extends ConsumerWidget {
  final PlaylistData list;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final void Function(List<PlaylistEntry> songs) onPlay;

  const _PlaylistRow({
    required this.list,
    required this.onTap,
    required this.onLongPress,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songsAsync = ref.watch(playlistSongsStreamProvider(list.id));
    final songs = songsAsync.valueOrNull ?? const <PlaylistEntry>[];
    final count = songs.length;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: SizedBox(
        height: 64,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          list.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: kTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$count 首歌曲',
                          style: const TextStyle(
                            fontSize: 13,
                            color: kTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _PlaylistPlayButton(
                    enabled: count > 0,
                    onPressed: () => onPlay(songs),
                  ),
                ],
              ),
            ),
            const Positioned(
              left: 20,
              right: 20,
              bottom: 0,
              child: SizedBox(
                height: 0.5,
                child: ColoredBox(color: kHair),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaylistPlayButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback onPressed;

  const _PlaylistPlayButton({required this.enabled, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final color = enabled ? kAccent : kTextTertiary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onPressed : null,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 1.3),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 2),
          child: Icon(Icons.play_arrow, size: 18, color: color),
        ),
      ),
    );
  }
}

class _Tips extends ConsumerWidget {
  final List<String> tips;
  final void Function(String) onPick;
  const _Tips({required this.tips, required this.onPick});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (tips.isEmpty) return const SizedBox.shrink();
    final query = ref.watch(searchKeywordProvider).trim();
    return ListView.builder(
      itemCount: tips.length,
      itemBuilder: (context, i) {
        final tip = tips[i];
        return InkWell(
          onTap: () => onPick(tip),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: kHair, width: 0.5),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search,
                  size: 16,
                  color: kTextSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(child: _HighlightedTip(tip: tip, query: query)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HighlightedTip extends StatelessWidget {
  final String tip;
  final String query;
  const _HighlightedTip({required this.tip, required this.query});

  @override
  Widget build(BuildContext context) {
    final lower = tip.toLowerCase();
    final q = query.toLowerCase();
    final idx = q.isEmpty ? -1 : lower.indexOf(q);
    const base = TextStyle(fontSize: 15, color: kTextPrimary);
    if (idx < 0) {
      return Text(
        tip,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: base,
      );
    }
    return Text.rich(
      TextSpan(
        children: [
          if (idx > 0)
            TextSpan(
              text: tip.substring(0, idx),
              style: const TextStyle(color: kTextSecondary, fontSize: 15),
            ),
          TextSpan(
            text: tip.substring(idx, idx + query.length),
            style: const TextStyle(
              color: kTextPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (idx + query.length < tip.length)
            TextSpan(
              text: tip.substring(idx + query.length),
              style: const TextStyle(color: kTextSecondary, fontSize: 15),
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _Results extends ConsumerWidget {
  final String keyword;
  const _Results({required this.keyword});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(searchResultsProvider(keyword));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('搜索失败：$e', textAlign: TextAlign.center),
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const Center(child: Text('没有结果'));
        }
        return ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, _) => const SongRowDivider(),
          itemBuilder: (context, i) => SongRow(
            info: list[i],
            showDownloadIndicator: false,
            onTap: () async {
              final handler = ref.read(audioHandlerProvider);
              await handler.enqueueAndPlay(list[i]);
            },
            onLongPress: () => _searchResultMenu(context, ref, list[i]),
          ),
        );
      },
    );
  }
}

Future<void> _searchResultMenu(
  BuildContext context,
  WidgetRef ref,
  MusicInfo info,
) async {
  final action = await showIOSActionSheet<String>(
    context: context,
    header: SongActionSheetHeader(song: info),
    actions: const [
      IOSActionSheetItem(
        icon: Icons.playlist_add,
        label: '加入收藏夹',
        value: 'add',
      ),
      IOSActionSheetItem(
        icon: Icons.file_download_outlined,
        label: '下载',
        value: 'download',
      ),
    ],
  );
  if (!context.mounted) return;
  if (action == 'add') {
    await showAddToPlaylistSheet(context, info);
  } else if (action == 'download') {
    await ref.read(downloadSchedulerProvider).enqueue(info, Quality.q320k);
    if (!context.mounted) return;
    FlocToast.show(context, message: '已加入下载队列');
  }
}
