import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../core/theme/tokens.dart';
import '../../core/toast/floc_toast.dart';
import '../../core/ui/ios_action_sheet.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import '../player/mini_player.dart';
import '../player/playback_queue.dart';
import '../player/providers.dart';
import '../settings/settings_page.dart';
import 'add_to_playlist_sheet.dart';
import 'library_providers.dart';
import 'playlist_detail_page.dart';

/// 我的库 tab. Layout matches ui-spec.md §三:
///   - Top: 最近播放 (horizontal scroller, top 10)
///   - Mid: 收藏夹 list
///   - Top-right button: 新建收藏夹
class LibraryPage extends ConsumerWidget {
  final VoidCallback onOpenPlayer;
  const LibraryPage({required this.onOpenPlayer, super.key});

  Future<void> _openPlaylist(BuildContext context, PlaylistData list) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlaylistDetailPage(
          playlistId: list.id,
          initialName: list.name,
          onOpenPlayer: onOpenPlayer,
        ),
      ),
    );
  }

  Future<void> _createPlaylist(BuildContext context, WidgetRef ref) async {
    final name = await askPlaylistName(context, title: '新建收藏夹');
    if (name == null || name.trim().isEmpty) return;
    await ref.read(playlistDaoProvider).create(name);
  }

  Future<void> _playlistMenu(
    BuildContext context,
    WidgetRef ref,
    PlaylistData list,
  ) async {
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
    if (!context.mounted) return;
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
      if (!context.mounted) return;
      FlocToast.show(context, message: '已删除"${list.name}"');
    }
  }

  Future<void> _playPlaylist(
    BuildContext context,
    WidgetRef ref,
    PlaylistData list,
    List<PlaylistEntry> songs,
  ) async {
    if (songs.isEmpty) return;
    final infos = songs.map((e) => e.info).toList(growable: false);
    await ref.read(audioHandlerProvider)
        .loadQueue(PlaybackQueue.playlist(infos));
    if (!context.mounted) return;
    onOpenPlayer();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: '设置',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _RecentRow(onOpenPlayer: onOpenPlayer)),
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
                    onPressed: () => _createPlaylist(context, ref),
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
                          onLongPress: () => _playlistMenu(context, ref, list),
                          onPlay: (songs) =>
                              _playPlaylist(context, ref, list, songs),
                        );
                      },
                      childCount: all.length,
                    ),
                  );
                },
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
            ),
          ),
          MiniPlayer(onTap: onOpenPlayer),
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
            height: 164,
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
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, i) {
                    final info = entries[i].info;
                    return _RecentCard(
                      info: info,
                      onTap: () async {
                        final handler = ref.read(audioHandlerProvider);
                        final all = await ref
                            .read(recentPlayedDaoProvider)
                            .listRecent();
                        final list = [for (final e in all) e.info];
                        final idx = list.indexWhere((m) => m.id == info.id);
                        await handler.loadQueue(
                          PlaybackQueue.recent(
                            list,
                            startIndex: idx < 0 ? 0 : idx,
                            mode: ref.read(modePreferencesProvider).load(),
                          ),
                        );
                        if (!context.mounted) return;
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
        width: 108,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: url == null || url.isEmpty
                  ? Container(
                      width: 108,
                      height: 108,
                      color: kChipBg,
                      child: const Icon(
                        Icons.music_note,
                        size: 36,
                        color: kTextTertiary,
                      ),
                    )
                  : Image.network(
                      url,
                      width: 108,
                      height: 108,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 108,
                        height: 108,
                        color: kChipBg,
                        child: const Icon(
                          Icons.music_note,
                          size: 36,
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
