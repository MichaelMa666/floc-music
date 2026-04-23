import 'package:shared_preferences/shared_preferences.dart';

import '../download/cache_manager.dart';

/// Persisted settings that UI exposes on the 设置 page. One thin wrapper
/// around SharedPreferences so defaults live in one place and typed getters
/// stay consistent across UI + runtime.
class AppSettings {
  static const _cacheCapKey = 'floc.cache.capBytes';

  final SharedPreferences _prefs;
  const AppSettings(this._prefs);

  int get cacheCapBytes =>
      _prefs.getInt(_cacheCapKey) ?? CacheManager.defaultCapBytes;
  Future<void> setCacheCapBytes(int bytes) =>
      _prefs.setInt(_cacheCapKey, bytes);
}
