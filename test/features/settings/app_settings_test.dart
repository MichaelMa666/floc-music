import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:floc_music/features/download/cache_manager.dart';
import 'package:floc_music/features/settings/app_settings.dart';
import 'package:floc_music/music_sdk/types.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults on a blank install', () async {
    final prefs = await SharedPreferences.getInstance();
    final s = AppSettings(prefs);
    expect(s.apiBaseUrl, 'https://lxmusicapi.onrender.com');
    expect(s.requestKey, 'share-v3');
    expect(s.defaultQuality, Quality.q320k);
    expect(s.cacheCapBytes, CacheManager.defaultCapBytes);
  });

  test('persists and reads back', () async {
    final prefs = await SharedPreferences.getInstance();
    final s = AppSettings(prefs);
    await s.setApiBaseUrl('  https://other.example  ');
    await s.setRequestKey('xyz');
    await s.setDefaultQuality(Quality.q128k);
    await s.setCacheCapBytes(1 * 1024 * 1024);
    expect(s.apiBaseUrl, 'https://other.example');
    expect(s.requestKey, 'xyz');
    expect(s.defaultQuality, Quality.q128k);
    expect(s.cacheCapBytes, 1 * 1024 * 1024);
  });

  test('quality falls back to q320k when stored value is garbage', () async {
    SharedPreferences.setMockInitialValues({
      'floc.player.defaultQuality': 'nope',
    });
    final prefs = await SharedPreferences.getInstance();
    expect(AppSettings(prefs).defaultQuality, Quality.q320k);
  });
}
