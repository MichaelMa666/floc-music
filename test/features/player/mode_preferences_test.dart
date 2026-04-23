import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:floc_music/features/player/mode_preferences.dart';
import 'package:floc_music/features/player/playback_queue.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('load default when nothing persisted', () async {
    final prefs = await SharedPreferences.getInstance();
    final mp = PlaybackModePreferences(prefs);
    expect(mp.load(), PlaybackMode.sequential);
  });

  test('load honors custom fallback', () async {
    final prefs = await SharedPreferences.getInstance();
    final mp = PlaybackModePreferences(prefs);
    expect(mp.load(fallback: PlaybackMode.random), PlaybackMode.random);
  });

  test('save + load round-trip for every mode', () async {
    final prefs = await SharedPreferences.getInstance();
    final mp = PlaybackModePreferences(prefs);
    for (final m in PlaybackMode.values) {
      await mp.save(m);
      expect(mp.load(), m);
    }
  });

  test('load falls back when stored value is garbage', () async {
    SharedPreferences.setMockInitialValues({'floc.player.mode': 'nope'});
    final prefs = await SharedPreferences.getInstance();
    expect(PlaybackModePreferences(prefs).load(), PlaybackMode.sequential);
  });

  test('clear removes the key', () async {
    final prefs = await SharedPreferences.getInstance();
    final mp = PlaybackModePreferences(prefs);
    await mp.save(PlaybackMode.random);
    await mp.clear();
    expect(mp.load(), PlaybackMode.sequential);
  });
}
