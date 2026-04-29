import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/database.dart';
import '../../core/toast/floc_toast.dart';
import '../bootstrap/dependencies.dart';
import '../player/mini_player.dart';
import '../player/player_page.dart';
import '../search/search_page.dart';
import '../settings/settings_page.dart';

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

class _HomeShellState extends ConsumerState<HomeShell> {
  StreamSubscription<List<DownloadEntry>>? _downloadsSub;
  Set<String> _seenDone = const {};
  Set<String> _seenFailed = const {};
  bool _primed = false;

  @override
  void initState() {
    super.initState();
    // Defer subscription to first frame so ref is usable.
    WidgetsBinding.instance.addPostFrameCallback((_) => _subscribe());
  }

  void _subscribe() {
    final dao = ref.read(downloadDaoProvider);
    _downloadsSub = dao.watchAll().listen(_onDownloadsChanged);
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
    _downloadsSub?.cancel();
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
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SettingsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SearchPage(
                onOpenSettings: _openSettings,
                onOpenPlayer: _openPlayer,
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

const MethodChannel _appChannel = MethodChannel('floc_music/app');
