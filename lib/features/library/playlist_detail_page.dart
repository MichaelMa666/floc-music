import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../core/toast/floc_toast.dart';
import '../../core/ui/ios_action_sheet.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import '../player/playback_queue.dart';
import '../player/providers.dart';
import '../share/share_song_sheet.dart';
import '../shared/song_row.dart';
import 'library_providers.dart';

/// Playlist detail. Tap a song → queue = the whole playlist, start at that
/// song. Long-press → iOS action sheet:
///   - 移除收藏夹  (always, just unlinks from this playlist)
///   - 删除下载    (only if a completed local download exists)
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

  Future<void> _confirmDeleteDownload(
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

  Future<void> _songMenu(
    BuildContext context,
    WidgetRef ref,
    MusicInfo info,
  ) async {
    final entry = await ref.read(downloadDaoProvider).findBySongKey(info.id);
    final hasDownload = entry?.status == DownloadStatus.done;
    if (!context.mounted) return;

    final action = await showIOSActionSheet<String>(
      context: context,
      header: SongActionSheetHeader(song: info),
      actions: [
        const IOSActionSheetItem(
          icon: Icons.qr_code_2,
          label: '分享',
          value: 'share',
        ),
        const IOSActionSheetItem(
          icon: Icons.playlist_remove,
          label: '移除收藏夹',
          value: 'remove',
          destructive: true,
        ),
        if (hasDownload)
          const IOSActionSheetItem(
            icon: Icons.delete_outline,
            label: '删除下载',
            value: 'deleteDownload',
            destructive: true,
          ),
      ],
    );
    if (!context.mounted) return;
    if (action == 'share') {
      await showShareSongSheet(context, info);
    } else if (action == 'remove') {
      await ref.read(playlistDaoProvider).removeSong(playlistId, info.id);
      if (!context.mounted) return;
      FlocToast.show(context, message: '已从收藏夹移除');
    } else if (action == 'deleteDownload') {
      await _confirmDeleteDownload(context, ref, info);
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
                showDownloadIndicator: false,
                onTap: () {
                  // Fire-and-forget: loadQueue 的同步首句已把 queue 广播出去,
                  // PlayerPage 拿到队列后自己进 buffering 态。await 它会让
                  // UI 多等 1-2s URL 解析,体感"第一次没反应",并且让滞后的
                  // 二次 push 可能在用户暂停后才落地("点暂停又弹一次")。
                  ref.read(audioHandlerProvider).loadQueue(
                    PlaybackQueue.playlist(
                      list,
                      startIndex: i,
                      mode: ref.read(modePreferencesProvider).load(),
                    ),
                  );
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
