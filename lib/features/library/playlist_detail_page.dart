import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/toast/floc_toast.dart';
import '../../core/ui/ios_action_sheet.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import '../player/playback_queue.dart';
import '../player/providers.dart';
import '../shared/song_row.dart';
import 'library_providers.dart';

/// Playlist detail. Tap a song → queue = the whole playlist, start at that
/// song. Long-press → iOS action sheet: 从收藏夹移除并删除.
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
    final action = await showIOSActionSheet<String>(
      context: context,
      header: SongActionSheetHeader(song: info),
      actions: const [
        IOSActionSheetItem(
          icon: Icons.delete_outline,
          label: '从收藏夹移除并删除',
          value: 'remove',
          destructive: true,
        ),
      ],
    );
    if (!context.mounted) return;
    if (action == 'remove') {
      await ref.read(playlistDaoProvider).removeSong(playlistId, info.id);
      if (!context.mounted) return;
      FlocToast.show(context, message: '已从收藏夹移除并删除');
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
            separatorBuilder: (_, _) => const SongRowDivider(),
            itemBuilder: (context, i) {
              final info = entries[i].info;
              return SongRow(
                info: info,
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
}
