import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../core/theme/tokens.dart';
import '../../core/toast/floc_toast.dart';
import '../../core/ui/ios_action_sheet.dart';
import '../../music_sdk/types.dart';
import '../bootstrap/dependencies.dart';
import '../audio/audio_home.dart';
import '../audio/audio_player_page.dart';
import '../audio/audio_providers.dart';
import '../library/add_to_playlist_sheet.dart';
import '../player/mini_player.dart';
import '../player/player_page.dart';
import '../player/providers.dart';
import '../search/search_page.dart';
import '../settings/settings_page.dart';
import '../share/share_codec.dart';

/// Search-as-home shell. Search and library are folded into a single page —
/// the gear button on the search header opens settings, while the idle search
/// state surfaces 最近播放 and 收藏夹 inline. Mini-player stays docked at the
/// bottom above the home indicator.
///
/// Also subscribes to download completions globally so the "下载完成" toast
/// fires no matter which page the user is on.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell>
    with WidgetsBindingObserver {
  StreamSubscription<List<DownloadEntry>>? _downloadsSub;
  StreamSubscription<String>? _playbackErrorSub;
  Set<String> _seenDone = const {};
  Set<String> _seenFailed = const {};
  bool _primed = false;

  /// Clipboard text already handled (or dismissed) this session, so the same
  /// 口令 isn't re-prompted every time the app returns to the foreground.
  String? _lastClipboardSeen;

  /// Guards against overlapping share prompts (e.g. resume firing twice).
  bool _handlingShare = false;

  /// 0 = 音乐 (search-as-home), 1 = 有声 (TODO placeholder).
  int _tab = 0;
  static const _tabPreferenceKey = 'home_tab_index';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Defer subscription to first frame so ref is usable.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreTab();
      _subscribe();
      // Cold start: a 口令 may already be on the clipboard.
      _checkClipboardForShare();
    });
  }

  void _restoreTab() {
    final saved = ref.read(sharedPreferencesProvider).getInt(_tabPreferenceKey);
    if (!mounted || saved == null || saved < 0 || saved > 1) return;
    setState(() => _tab = saved);
  }

  void _setTab(int index) {
    setState(() => _tab = index);
    ref.read(sharedPreferencesProvider).setInt(_tabPreferenceKey, index);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Returning to the foreground is the moment a freshly-copied 口令 lands.
    if (state == AppLifecycleState.resumed) {
      _checkClipboardForShare();
    }
  }

  void _subscribe() {
    final dao = ref.read(downloadDaoProvider);
    _downloadsSub = dao.watchAll().listen(_onDownloadsChanged);
    _playbackErrorSub = ref.read(audioHandlerProvider).errorStream.listen((
      message,
    ) {
      if (!mounted) return;
      FlocToast.show(
        context,
        message: message,
        icon: Icons.error_outline,
        duration: const Duration(seconds: 4),
      );
    });
  }

  /// On launch / foreground, reads the clipboard and — if it carries a
  /// floc_music 口令 we haven't acted on yet — offers to play / save the shared
  /// song. Silent when the clipboard holds nothing recognizable.
  Future<void> _checkClipboardForShare() async {
    if (_handlingShare) return;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty || text == _lastClipboardSeen) return;
    _lastClipboardSeen = text;

    final info = extractSongLink(text);
    if (info == null) return;
    await _handleSharedSong(info);
  }

  Future<void> _handleSharedSong(MusicInfo info) async {
    if (_handlingShare || !mounted) return;
    _handlingShare = true;
    try {
      final action = await showIOSActionSheet<String>(
        context: context,
        header: SongActionSheetHeader(song: info, caption: '🎵 来自好友的分享'),
        actions: const [
          IOSActionSheetItem(
            icon: Icons.play_circle_outline,
            label: '播放',
            value: 'play',
          ),
          IOSActionSheetItem(
            icon: Icons.playlist_add,
            label: '加入收藏夹',
            value: 'add',
          ),
        ],
      );
      if (!mounted) return;
      if (action == 'play') {
        await ref.read(audioHandlerProvider).enqueueAndPlay(info);
      } else if (action == 'add') {
        await showAddToPlaylistSheet(context, info);
      }
    } finally {
      _handlingShare = false;
    }
  }

  void _onDownloadsChanged(List<DownloadEntry> rows) {
    // First emission primes the "already known" sets so we don't spam toasts
    // for downloads completed in previous sessions.
    if (!_primed) {
      _seenDone = {
        for (final r in rows)
          if (r.status == DownloadStatus.done) r.info.id,
      };
      _seenFailed = {
        for (final r in rows)
          if (r.status == DownloadStatus.failed) r.info.id,
      };
      _primed = true;
      return;
    }

    for (final row in rows) {
      final id = row.info.id;
      if (row.status == DownloadStatus.done && !_seenDone.contains(id)) {
        _seenDone = {..._seenDone, id};
        _seenFailed = _seenFailed.where((e) => e != id).toSet();
        if (mounted) {
          FlocToast.show(context, message: '${row.info.name} 下载完成');
        }
      } else if (row.status == DownloadStatus.failed &&
          !_seenFailed.contains(id)) {
        _seenFailed = {..._seenFailed, id};
        if (mounted) {
          FlocToast.show(
            context,
            message: '${row.info.name} 下载失败',
            icon: Icons.error_outline,
          );
        }
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _downloadsSub?.cancel();
    _playbackErrorSub?.cancel();
    super.dispose();
  }

  void _openPlayer() {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: true,
        pageBuilder: (_, _, _) => const PlayerPage(),
        transitionsBuilder: (_, anim, _, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
            child: child,
          );
        },
      ),
    );
  }

  void _openSettings() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SettingsPage()));
  }

  void _openAudioResume(AudioResumeEntry entry) {
    final player = ref.read(audioBookPlayerProvider);
    final now = player.nowPlaying;
    if (now == null ||
        now.book.key != entry.book.key ||
        now.index != entry.episode.index) {
      unawaited(
        player.open(
          entry.book,
          index: entry.episode.index,
          cid: entry.episode.cid,
          title: entry.episode.title,
          total: entry.totalEpisodes,
          startAt: entry.position,
        ),
      );
    } else if (!player.playing) {
      // The startup restore intentionally prepares the last episode without
      // playing. The header shortcut is an explicit one-tap resume action.
      unawaited(player.play());
    }
    openAudioPlayerPage(context);
  }

  @override
  Widget build(BuildContext context) {
    final audioResume = ref.watch(audioResumeProvider).valueOrNull;
    final scaffold = Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _HomeTabBar(
              index: _tab,
              onChanged: _setTab,
              onOpenSettings: _openSettings,
              audioResume: audioResume,
              onOpenAudioResume: audioResume == null
                  ? null
                  : () => _openAudioResume(audioResume),
            ),
            Expanded(
              child: IndexedStack(
                index: _tab,
                children: [
                  SearchPage(onOpenPlayer: _openPlayer),
                  const AudioHome(),
                ],
              ),
            ),
            MiniPlayer(onTap: _openPlayer),
          ],
        ),
      ),
    );
    // On Android, system-back at the root would call finish() and kill the
    // process (and with it the player). Intercept root-level pop and ask
    // the platform to just push us to the background instead.
    if (Platform.isAndroid) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          await _appChannel.invokeMethod('moveToBackground');
        },
        child: scaffold,
      );
    }
    return scaffold;
  }
}

/// Top-of-home segmented switch between 音乐 (search-as-home) and 有声.
/// iOS-style: two centered labels, the active one in accent + bold with a
/// short underline indicator.
class _HomeTabBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onOpenSettings;
  final AudioResumeEntry? audioResume;
  final VoidCallback? onOpenAudioResume;
  const _HomeTabBar({
    required this.index,
    required this.onChanged,
    required this.onOpenSettings,
    required this.audioResume,
    required this.onOpenAudioResume,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: kBg,
        border: Border(bottom: BorderSide(color: kHair, width: 0.5)),
      ),
      padding: const EdgeInsets.only(top: 6),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _HomeTab(
                label: '音乐',
                selected: index == 0,
                onTap: () => onChanged(0),
              ),
              const SizedBox(width: 28),
              _HomeTab(
                label: '有声',
                selected: index == 1,
                onTap: () => onChanged(1),
              ),
              if (audioResume != null) ...[
                const SizedBox(width: 6),
                _ResumeButton(onTap: onOpenAudioResume!),
              ],
            ],
          ),
          Positioned(
            right: 12,
            child: _CircleButton(
              icon: Icons.settings_outlined,
              onTap: onOpenSettings,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResumeButton extends StatelessWidget {
  final VoidCallback onTap;
  const _ResumeButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '继续收听有声',
      child: Material(
        color: kAccent.withValues(alpha: 0.09),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const SizedBox(
            width: 30,
            height: 30,
            child: Icon(Icons.headphones_rounded, size: 18, color: kAccent),
          ),
        ),
      ),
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
          width: 34,
          height: 34,
          child: Icon(icon, size: 20, color: kTextSecondary),
        ),
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _HomeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 17,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? kTextPrimary : kTextSecondary,
                letterSpacing: -0.2,
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            height: 2.5,
            width: selected ? 20 : 0,
            decoration: BoxDecoration(
              color: kAccent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 2),
        ],
      ),
    );
  }
}

const MethodChannel _appChannel = MethodChannel('floc_music/app');
