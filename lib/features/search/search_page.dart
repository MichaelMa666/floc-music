import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import '../download/download_indicator.dart';
import '../library/add_to_playlist_sheet.dart';
import '../player/playback_queue.dart';
import '../player/providers.dart';
import 'search_providers.dart';

/// Search tab — input box on top, tip suggestions while typing, result list
/// after submit. Tap a result → single-song search queue + play.
class SearchPage extends ConsumerStatefulWidget {
  final VoidCallback onOpenPlayer;
  const SearchPage({required this.onOpenPlayer, super.key});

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
    // ui-spec §二: 搜索框自动获焦. Defer so the initial frame lays out first.
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    final tips = ref.watch(tipSearchControllerProvider);
    final submitted = _submitted;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            decoration: InputDecoration(
              hintText: '搜索歌曲 / 歌手',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _controller.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _controller.clear();
                        _onChanged('');
                        setState(() => _submitted = null);
                      },
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              filled: true,
            ),
            onChanged: (v) {
              setState(() {}); // refresh suffix
              _onChanged(v);
            },
            onSubmitted: _onSubmit,
            textInputAction: TextInputAction.search,
          ),
        ),
        Expanded(
          child: submitted == null
              ? _Tips(tips: tips, onPick: (tip) {
                  _controller.text = tip;
                  _onSubmit(tip);
                })
              : _Results(keyword: submitted, onOpenPlayer: widget.onOpenPlayer),
        ),
      ],
    );
  }
}

class _Tips extends StatelessWidget {
  final List<String> tips;
  final void Function(String) onPick;
  const _Tips({required this.tips, required this.onPick});

  @override
  Widget build(BuildContext context) {
    if (tips.isEmpty) {
      return const Center(
        child: Text('输入关键字开始搜索', style: TextStyle(color: Colors.grey)),
      );
    }
    return ListView.builder(
      itemCount: tips.length,
      itemBuilder: (context, i) => ListTile(
        leading: const Icon(Icons.search),
        title: Text(tips[i]),
        onTap: () => onPick(tips[i]),
      ),
    );
  }
}

class _Results extends ConsumerWidget {
  final String keyword;
  final VoidCallback onOpenPlayer;
  const _Results({required this.keyword, required this.onOpenPlayer});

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
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, i) => _ResultTile(
            info: list[i],
            onTap: () async {
              final handler = ref.read(audioHandlerProvider);
              await handler.loadQueue(PlaybackQueue.search(list[i]));
              if (!context.mounted) return;
              onOpenPlayer();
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
            leading: const Icon(Icons.download_outlined),
            title: const Text('下载'),
            onTap: () => Navigator.of(context).pop('download'),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted) return;
  if (action == 'add') {
    await showAddToPlaylistSheet(context, info);
  } else if (action == 'download') {
    await ref.read(downloadSchedulerProvider).enqueue(info, Quality.q320k);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已加入下载队列')),
    );
  }
}

class _ResultTile extends StatelessWidget {
  final MusicInfo info;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  const _ResultTile({
    required this.info,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final interval = info.interval;
    final durStr = interval == null
        ? ''
        : '${interval.inMinutes.toString().padLeft(2, '0')}:'
            '${(interval.inSeconds % 60).toString().padLeft(2, '0')}';
    return ListTile(
      leading: _thumb(context),
      title: Text(info.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${info.singer} · ${info.source.displayName}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(durStr, style: Theme.of(context).textTheme.bodySmall),
          DownloadIndicator(info: info),
        ],
      ),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }

  Widget _thumb(BuildContext context) {
    final url = info.meta.picUrl;
    const size = 48.0;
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
