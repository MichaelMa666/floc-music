import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../core/toast/floc_toast.dart';
import '../../core/ui/ios_action_sheet.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import '../library/add_to_playlist_sheet.dart';
import '../player/playback_queue.dart';
import '../player/providers.dart';
import '../shared/song_row.dart';
import 'search_providers.dart';

/// Search home — iOS-style pill input + person icon on the right.
/// The person icon is the only entry point to 我的 (library) since the design
/// dropped the top Search/Library tabs.
class SearchPage extends ConsumerStatefulWidget {
  final VoidCallback onOpenLibrary;
  const SearchPage({required this.onOpenLibrary, super.key});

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
    // ui-spec §二: 搜索框自动获焦. Defer so the initial frame lays out first.
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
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
                icon: Icons.person_outline,
                onTap: widget.onOpenLibrary,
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
                  : const _EmptyState())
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

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: kChipBg,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.music_note,
              color: kTextTertiary,
              size: 40,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            '搜索你喜欢的音乐',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w500,
              color: kTextPrimary,
            ),
          ),
        ],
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
            onTap: () async {
              final handler = ref.read(audioHandlerProvider);
              await handler.loadQueue(PlaybackQueue.search(list[i]));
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
