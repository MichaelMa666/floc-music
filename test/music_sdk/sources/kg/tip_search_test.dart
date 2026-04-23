import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/music_sdk/sources/kg/tip_search.dart';

import '../../_fake_dio.dart';

void main() {
  test('returns HintInfo strings from the first record bucket', () async {
    final dio = fakeDio(
      (_) => [
        {
          'RecordDatas': [
            {'HintInfo': '周杰伦'},
            {'HintInfo': '周杰伦 稻香'},
            {'HintInfo': '周杰伦 晴天'},
          ],
        },
      ],
    );
    final tips = await KgTipSearch(dio).tipSearch('周杰伦');
    expect(tips, ['周杰伦', '周杰伦 稻香', '周杰伦 晴天']);
  });

  test('sends the referer header expected by kg', () async {
    final adapter = FakeHttpAdapter(
      (_) => [
        {'RecordDatas': []},
      ],
    );
    final dio = fakeDio((_) => null);
    dio.httpClientAdapter = adapter;
    await KgTipSearch(dio).tipSearch('x');
    expect(
      adapter.requests.single.headers['referer'],
      'https://www.kugou.com/',
    );
  });

  test('empty / missing RecordDatas yields empty list', () async {
    final dio = fakeDio(
      (_) => [
        {'RecordDatas': []},
      ],
    );
    expect(await KgTipSearch(dio).tipSearch('x'), isEmpty);
  });

  test('network error is swallowed and tips come back empty', () async {
    final dio = fakeDio((_) => Exception('boom'));
    expect(await KgTipSearch(dio).tipSearch('x'), isEmpty);
  });

  test('unexpected top-level shape yields empty list', () async {
    final dio = fakeDio((_) => {'not': 'a list'});
    expect(await KgTipSearch(dio).tipSearch('x'), isEmpty);
  });
}
