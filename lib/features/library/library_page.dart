import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import '../player/playback_queue.dart';
import '../player/providers.dart';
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
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('重命名'),
              onTap: () => Navigator.of(context).pop('rename'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('删除'),
              onTap: () => Navigator.of(context).pop('delete'),
            ),
          ],
        ),
      ),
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
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _RecentRow(onOpenPlayer: onOpenPlayer)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Text('收藏夹', style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.add),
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
                        return ListTile(
                          leading: const Icon(Icons.folder_outlined),
                          title: Text(list.name),
                          onTap: () => _openPlaylist(context, list),
                          onLongPress: () => _playlistMenu(context, ref, list),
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
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.playlist_add),
              title: const Text('加入收藏夹'),
              onTap: () => Navigator.of(context).pop('add'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('从最近播放移除'),
              onTap: () => Navigator.of(context).pop('remove'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'add') {
      await showAddToPlaylistSheet(context, info);
    } else if (action == 'remove') {
      await ref.read(recentPlayedDaoProvider).remove(info.id);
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              '最近播放',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          SizedBox(
            height: 150,
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('加载失败：$e')),
              data: (entries) {
                if (entries.isEmpty) {
                  return const Center(
                    child: Text(
                      '还没有播放记录',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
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
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: SizedBox(
        width: 108,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: url == null || url.isEmpty
                  ? Container(
                      width: 108,
                      height: 108,
                      color:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.music_note, size: 48),
                    )
                  : Image.network(
                      url,
                      width: 108,
                      height: 108,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 108,
                        height: 108,
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        child: const Icon(Icons.music_note, size: 48),
                      ),
                    ),
            ),
            const SizedBox(height: 4),
            Text(
              info.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            Text(
              info.singer,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
