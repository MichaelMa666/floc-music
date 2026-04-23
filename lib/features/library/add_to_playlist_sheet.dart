import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import 'library_providers.dart';

/// Bottom sheet listing every playlist with a "+" new-playlist row on top.
/// Each row is a checkbox reflecting whether [song] is already a member; tap
/// toggles membership. Mirrors ui-spec.md M6 note:
///   "弹一个 bottom sheet 列出所有现有夹（含搜索框若夹太多），顶部留'新建收
///    藏夹…' 按钮；不做两级菜单"
Future<void> showAddToPlaylistSheet(BuildContext context, MusicInfo song) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AddToPlaylistSheet(song: song),
  );
}

class _AddToPlaylistSheet extends ConsumerStatefulWidget {
  final MusicInfo song;
  const _AddToPlaylistSheet({required this.song});

  @override
  ConsumerState<_AddToPlaylistSheet> createState() => _AddToPlaylistSheetState();
}

class _AddToPlaylistSheetState extends ConsumerState<_AddToPlaylistSheet> {
  final _filterCtrl = TextEditingController();
  String _filter = '';

  @override
  void dispose() {
    _filterCtrl.dispose();
    super.dispose();
  }

  Future<void> _createAndAdd() async {
    final name = await _askName(context, title: '新建收藏夹');
    if (name == null || name.trim().isEmpty) return;
    final dao = ref.read(playlistDaoProvider);
    final list = await dao.create(name);
    await dao.addSong(list.id, widget.song);
    if (!mounted) return;
    Navigator.of(context).maybePop();
    ref.invalidate(playlistsContainingProvider(widget.song.id));
  }

  @override
  Widget build(BuildContext context) {
    final playlistsAsync = ref.watch(playlistsStreamProvider);
    final containingAsync =
        ref.watch(playlistsContainingProvider(widget.song.id));

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  const Text('加入收藏夹', style: TextStyle(fontSize: 16)),
                  const Spacer(),
                  TextButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('新建'),
                    onPressed: _createAndAdd,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _filterCtrl,
                decoration: const InputDecoration(
                  hintText: '搜索收藏夹',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _filter = v.trim()),
              ),
            ),
            Flexible(
              child: playlistsAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('加载失败：$e'),
                ),
                data: (all) {
                  final filtered = _filter.isEmpty
                      ? all
                      : all.where((p) => p.name.contains(_filter)).toList();
                  if (filtered.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('没有符合的收藏夹，点"新建"添加一个'),
                    );
                  }
                  final containing = containingAsync.valueOrNull ?? {};
                  return ListView.builder(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    itemBuilder: (context, i) {
                      final list = filtered[i];
                      final already = containing.contains(list.id);
                      return CheckboxListTile(
                        value: already,
                        title: Text(list.name),
                        onChanged: (v) async {
                          final dao = ref.read(playlistDaoProvider);
                          if (v == true) {
                            await dao.addSong(list.id, widget.song);
                          } else {
                            await dao.removeSong(list.id, widget.song.id);
                          }
                          ref.invalidate(
                            playlistsContainingProvider(widget.song.id),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

/// Small helper: prompt for a single text value. Returns null on cancel or
/// whitespace-only input.
Future<String?> _askName(BuildContext context,
    {required String title, String? initial}) async {
  final ctrl = TextEditingController(text: initial);
  final result = await showDialog<String?>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        decoration: const InputDecoration(hintText: '名称'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(ctrl.text),
          child: const Text('确定'),
        ),
      ],
    ),
  );
  ctrl.dispose();
  return result;
}

Future<String?> askPlaylistName(BuildContext context,
        {required String title, String? initial}) =>
    _askName(context, title: title, initial: initial);
