import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../core/theme/tokens.dart';
import '../../core/toast/floc_toast.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import 'library_providers.dart';

/// iOS-style action sheet for "加入收藏夹". Matches docs/floc-music
/// HomeActionSheet:
///   - Two rounded translucent blocks with an 8pt gap
///   - Top block: song preview header, "加入收藏夹" label, new-playlist row,
///     list of existing playlists with cover / name / count / +
///   - Bottom block: centered accent "取消" button
Future<void> showAddToPlaylistSheet(BuildContext context, MusicInfo song) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    builder: (_) => _AddToPlaylistSheet(song: song),
  );
}

class _AddToPlaylistSheet extends ConsumerWidget {
  final MusicInfo song;
  const _AddToPlaylistSheet({required this.song});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistsAsync = ref.watch(playlistsStreamProvider);
    final containingAsync = ref.watch(playlistsContainingProvider(song.id));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Main translucent block
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.65,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  color: const Color(0xEEF2F2F7),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SongHeader(song: song),
                      const _SectionLabel(text: '加入收藏夹'),
                      _NewPlaylistRow(
                        onTap: () => _createAndAdd(context, ref),
                      ),
                      Flexible(
                        child: playlistsAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.all(20),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                          error: (e, _) => Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text('加载失败：$e'),
                          ),
                          data: (playlists) {
                            if (playlists.isEmpty) return const SizedBox.shrink();
                            final containing = containingAsync.valueOrNull ?? {};
                            return ListView.builder(
                              shrinkWrap: true,
                              itemCount: playlists.length,
                              itemBuilder: (context, i) {
                                final p = playlists[i];
                                final isLast = i == playlists.length - 1;
                                return _PlaylistRow(
                                  playlist: p,
                                  alreadyIn: containing.contains(p.id),
                                  showDivider: !isLast,
                                  onTap: () => _toggle(context, ref, p, containing),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Cancel block
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Material(
                color: const Color(0xEEFFFFFF),
                child: InkWell(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Center(
                      child: Text(
                        '取消',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          color: kAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    PlaylistData playlist,
    Set<int> containing,
  ) async {
    final dao = ref.read(playlistDaoProvider);
    final wasIn = containing.contains(playlist.id);
    if (wasIn) {
      await dao.removeSong(playlist.id, song.id);
    } else {
      await dao.addSong(playlist.id, song);
    }
    ref.invalidate(playlistsContainingProvider(song.id));
    if (!context.mounted) return;
    FlocToast.show(
      context,
      message: wasIn ? '已从"${playlist.name}"移除' : '已加入"${playlist.name}"',
      icon: wasIn ? Icons.remove_circle_outline : Icons.check_circle_outline,
    );
  }

  Future<void> _createAndAdd(BuildContext context, WidgetRef ref) async {
    final name = await _askName(context, title: '新建收藏夹');
    if (name == null || name.trim().isEmpty) return;
    final dao = ref.read(playlistDaoProvider);
    final list = await dao.create(name);
    await dao.addSong(list.id, song);
    ref.invalidate(playlistsContainingProvider(song.id));
    if (!context.mounted) return;
    FlocToast.show(context, message: '已加入"${list.name}"');
  }
}

class _SongHeader extends StatelessWidget {
  final MusicInfo song;
  const _SongHeader({required this.song});

  @override
  Widget build(BuildContext context) {
    final interval = song.interval;
    final durStr = interval == null
        ? ''
        : '${interval.inMinutes.toString().padLeft(2, '0')}:'
            '${(interval.inSeconds % 60).toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: kHair, width: 0.5)),
      ),
      child: Row(
        children: [
          _Thumb(info: song, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: kTextPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  durStr.isEmpty ? song.singer : '${song.singer} · $durStr',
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
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            color: kTextSecondary,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

class _NewPlaylistRow extends StatelessWidget {
  final VoidCallback onTap;
  const _NewPlaylistRow({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: kHair, width: 0.5)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: kChipBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.add, size: 22, color: kAccent),
            ),
            const SizedBox(width: 12),
            const Text(
              '新建收藏夹',
              style: TextStyle(fontSize: 15, color: kAccent),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaylistRow extends StatelessWidget {
  final PlaylistData playlist;
  final bool alreadyIn;
  final bool showDivider;
  final VoidCallback onTap;

  const _PlaylistRow({
    required this.playlist,
    required this.alreadyIn,
    required this.showDivider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          border: showDivider
              ? const Border(bottom: BorderSide(color: kHair, width: 0.5))
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: kChipBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.folder_outlined,
                size: 20,
                color: kTextSecondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    playlist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      color: kTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
              ),
            ),
            Icon(
              alreadyIn ? Icons.check : Icons.add,
              size: 20,
              color: kAccent,
            ),
          ],
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  final MusicInfo info;
  final double size;
  const _Thumb({required this.info, required this.size});

  @override
  Widget build(BuildContext context) {
    final url = info.meta.picUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: url == null || url.isEmpty
          ? Container(
              width: size,
              height: size,
              color: kChipBg,
              child: const Icon(Icons.music_note, color: kTextTertiary),
            )
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: size,
                height: size,
                color: kChipBg,
                child: const Icon(Icons.music_note, color: kTextTertiary),
              ),
            ),
    );
  }
}

/// Small helper: prompt for a single text value. Returns null on cancel or
/// whitespace-only input.
Future<String?> _askName(BuildContext context,
    {required String title, String? initial}) async {
  var current = initial ?? '';
  return showDialog<String?>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        decoration: const InputDecoration(hintText: '名称'),
        onChanged: (v) => current = v,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(current),
          child: const Text('确定'),
        ),
      ],
    ),
  );
}

Future<String?> askPlaylistName(BuildContext context,
        {required String title, String? initial}) =>
    _askName(context, title: title, initial: initial);
