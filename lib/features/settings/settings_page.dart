import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../audio/audio_providers.dart';
import '../bootstrap/dependencies.dart';

/// Settings page — iOS grouped list style. Matches docs/floc-music
/// SettingsScreen:
///   - Background tinted bg-2 (#F2F2F7)
///   - Small uppercase section labels (12pt gray)
///   - White rounded-12 cards per section
///   - 44h rows with leading label + trailing value/chevron/toggle
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  int _cacheBytes = 0;
  int _audioCacheBytes = 0;
  bool _loadingCache = true;

  @override
  void initState() {
    super.initState();
    _refreshCache();
  }

  Future<void> _refreshCache() async {
    setState(() => _loadingCache = true);
    final cm = ref.read(cacheManagerProvider);
    final results = await Future.wait([
      cm.totalBytes(),
      ref.read(audioCacheManagerProvider).totalBytes(),
    ]);
    if (!mounted) return;
    setState(() {
      _cacheBytes = results[0];
      _audioCacheBytes = results[1];
      _loadingCache = false;
    });
  }

  Future<void> _confirmClearAudioCache() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('清除有声缓存'),
        content: const Text('会删除所有已缓存的有声剧集，续播记录不会删除。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('清除'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(audioCacheManagerProvider).clearAll();
      await _refreshCache();
    }
  }

  Future<void> _confirmClearCache() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('清除缓存'),
        content: const Text('会删除所有已下载的本地文件，确认？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('清除'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(cacheManagerProvider).clearAll();
      await _refreshCache();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg2,
      appBar: AppBar(backgroundColor: kBg2, title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _Group(
            label: '缓存',
            children: [
              _Row(
                label: '音乐缓存',
                trailing: _loadingCache
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : _TrailingText(_fmtBytes(_cacheBytes)),
              ),
              _Row(
                label: '有声缓存',
                trailing: _loadingCache
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : _TrailingText(_fmtBytes(_audioCacheBytes)),
              ),
              _Row(
                label: '自动缓存后10集（仅 Wi-Fi）',
                trailing: Switch.adaptive(
                  value: ref.read(audioBookPlayerProvider).autoCache,
                  onChanged: (on) async {
                    await ref.read(audioBookPlayerProvider).setAutoCache(on);
                    if (mounted) setState(() {});
                  },
                ),
              ),
              _Row(
                label: '清除音乐缓存',
                destructive: true,
                trailing: const _Chevron(),
                onTap: _confirmClearCache,
              ),
              _Row(
                label: '清除有声缓存',
                destructive: true,
                trailing: const _Chevron(),
                onTap: _confirmClearAudioCache,
              ),
            ],
          ),
          const SizedBox(height: 28),
          const _Group(
            label: '关于',
            children: [
              _Row(label: 'floc music', trailing: _TrailingText('个人多源音乐 app')),
            ],
          ),
        ],
      ),
    );
  }

  String _fmtBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit += 1;
    }
    return '${value.toStringAsFixed(2)} ${units[unit]}';
  }
}

class _Group extends StatelessWidget {
  final String label;
  final List<Widget> children;
  const _Group({required this.label, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: kTextSecondary,
              letterSpacing: 0.4,
            ),
          ),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            color: kBg,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i < children.length - 1)
                    const Padding(
                      padding: EdgeInsets.only(left: 16),
                      child: Divider(height: 0.5, thickness: 0.5, color: kHair),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;

  const _Row({
    required this.label,
    this.trailing,
    this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 44,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    color: destructive ? kDanger : kTextPrimary,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

class _TrailingText extends StatelessWidget {
  final String text;
  const _TrailingText(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 15, color: kTextSecondary),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) {
    return const Icon(Icons.chevron_right, size: 18, color: kTextTertiary);
  }
}
