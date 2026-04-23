import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import '../player/playback_queue.dart';
import '../player/providers.dart';
import 'library_providers.dart';

/// Playlist detail. Tap a song → queue = the whole playlist, start at that
/// song. Long-press → add to other playlist / remove from this list.
class PlaylistDetailPage extends ConsumerWidget {
  final int playlistId;
  final String initialName;
  final VoidCallback onOpenPlayer;

  const PlaylistDetailPage({
    required this.playlistId,
    required this.initialName,
    required this.onOpenPlayer,
    super.key,
  });

  Future<void> _songMenu(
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
              leading: const Icon(Icons.delete_outline),
              title: const Text('从收藏夹移除'),
              onTap: () => Navigator.of(context).pop('remove'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'remove') {
      await ref.read(playlistDaoProvider).removeSong(playlistId, info.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songsAsync = ref.watch(playlistSongsStreamProvider(playlistId));
    return Scaffold(
      appBar: AppBar(
        title: Text(initialName),
      ),
      body: songsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败：$e')),
        data: (entries) {
          if (entries.isEmpty) {
            return const Center(child: Text('收藏夹为空'));
          }
          final list = [for (final e in entries) e.info];
          return ListView.separated(
            itemCount: entries.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final info = entries[i].info;
              return ListTile(
                leading: _thumb(context, info),
                title: Text(info.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${info.singer} · ${info.source.displayName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () async {
                  final handler = ref.read(audioHandlerProvider);
                  await handler.loadQueue(
                    PlaybackQueue.playlist(
                      list,
                      startIndex: i,
                      mode: ref.read(modePreferencesProvider).load(),
                    ),
                  );
                  if (!context.mounted) return;
                  onOpenPlayer();
                },
                onLongPress: () => _songMenu(context, ref, info),
              );
            },
          );
        },
      ),
    );
  }

  Widget _thumb(BuildContext context, MusicInfo info) {
    const size = 48.0;
    final url = info.meta.picUrl;
    if (url == null || url.isEmpty) {
      return Container(
        width: size,
        height: size,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.music_note),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.network(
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
