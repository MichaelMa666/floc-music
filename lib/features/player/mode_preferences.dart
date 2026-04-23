import 'package:shared_preferences/shared_preferences.dart';

import 'playback_queue.dart';

/// Persists the user's last-chosen non-search playback mode.
///
/// Spec (docs/plan.md M4):
///   播放模式状态保留：从搜索进入会强制单曲循环，但用户上次手动选择的模式
///   （顺序/随机/单曲）持久化到 shared_preferences；从非搜索来源（收藏夹/最近
///   播放）切入时恢复该模式
///
/// The search scenario is NOT recorded here — only user-visible mode changes
/// from a playlist / recent queue get written.
class PlaybackModePreferences {
  static const _prefsKey = 'floc.player.mode';

  final SharedPreferences _prefs;
  const PlaybackModePreferences(this._prefs);

  /// Load the saved mode. Default is [PlaybackMode.sequential] — most users
  /// expect linear playback first time they open a playlist.
  PlaybackMode load({PlaybackMode fallback = PlaybackMode.sequential}) {
    final code = _prefs.getString(_prefsKey);
    if (code == null) return fallback;
    return PlaybackModeX.fromCode(code) ?? fallback;
  }

  /// Save a mode. Caller is expected to skip [QueueSource.search] contexts.
  Future<void> save(PlaybackMode mode) =>
      _prefs.setString(_prefsKey, mode.code);

  Future<void> clear() => _prefs.remove(_prefsKey);
}
