import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/wy/tip_search.dart';

import '../../_fake_dio.dart';

void main() {
  test('formats each song as "<name> - <artists joined>"', () async {
    final dio = fakeDio(
      (_) => {
        'code': 200,
        'result': {
          'songs': [
            {
              'name': '晴天',
              'artists': [
                {'name': '周杰伦'},
              ],
            },
            {
              'name': 'Hello',
              'artists': [
                {'name': 'Adele'},
                {'name': 'feat'},
              ],
            },
          ],
        },
      },
    );
    final tips = await WyTipSearch(dio).tipSearch('x');
    expect(tips, ['晴天 - 周杰伦', 'Hello - Adele、feat']);
  });

  test('code != 200 yields empty tips', () async {
    final dio = fakeDio((_) => {'code': 500});
    expect(await WyTipSearch(dio).tipSearch('x'), isEmpty);
  });

  test('malformed body yields empty tips', () async {
    final dio = fakeDio((_) => {'code': 200, 'result': 'not a map'});
    expect(await WyTipSearch(dio).tipSearch('x'), isEmpty);
  });

  test('POSTs form body with params + encSecKey to /weapi/search/suggest/web', () async {
    final adapter = FakeHttpAdapter(
      (_) => {
        'code': 200,
        'result': {'songs': []},
      },
    );
    final dio = fakeDio((_) => null);
    dio.httpClientAdapter = adapter;
    await WyTipSearch(dio).tipSearch('hi');
    final req = adapter.requests.single;
    expect(req.method, 'POST');
    expect(req.path, contains('music.163.com/weapi/search/suggest/web'));
    expect(req.contentType, contains('application/x-www-form-urlencoded'));
    final data = req.data as Map;
    expect(data['params'], isA<String>());
    expect(data['encSecKey'], isA<String>());
  });

  test('network error is swallowed (returns empty)', () async {
    final dio = fakeDio((_) => Exception('boom'));
    expect(await WyTipSearch(dio).tipSearch('x'), isEmpty);
  });
}
