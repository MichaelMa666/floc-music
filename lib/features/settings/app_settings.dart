import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants.dart';
import '../../music_sdk/types.dart';
import '../download/cache_manager.dart';

/// Persisted settings that UI exposes on the 设置 page. One thin wrapper
/// around SharedPreferences so defaults live in one place and typed getters
/// stay consistent across UI + runtime.
class AppSettings {
  static const _apiBaseKey = 'floc.api.base';
  static const _requestKeyKey = 'floc.api.requestKey';
  static const _qualityKey = 'floc.player.defaultQuality';
  static const _cacheCapKey = 'floc.cache.capBytes';

  final SharedPreferences _prefs;
  const AppSettings(this._prefs);

  String get apiBaseUrl =>
      _prefs.getString(_apiBaseKey) ?? kDefaultMusicUrlApiBase;
  Future<void> setApiBaseUrl(String value) =>
      _prefs.setString(_apiBaseKey, value.trim());

  String get requestKey =>
      _prefs.getString(_requestKeyKey) ?? kDefaultMusicUrlApiKey;
  Future<void> setRequestKey(String value) =>
      _prefs.setString(_requestKeyKey, value.trim());

  Quality get defaultQuality {
    final code = _prefs.getString(_qualityKey);
    return code == null
        ? Quality.q320k
        : (QualityX.fromCode(code) ?? Quality.q320k);
  }
  Future<void> setDefaultQuality(Quality q) =>
      _prefs.setString(_qualityKey, q.code);

  int get cacheCapBytes =>
      _prefs.getInt(_cacheCapKey) ?? CacheManager.defaultCapBytes;
  Future<void> setCacheCapBytes(int bytes) =>
      _prefs.setInt(_cacheCapKey, bytes);
}
