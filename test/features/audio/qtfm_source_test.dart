import 'package:flutter_test/flutter_test.dart';
import 'package:floc_music/features/audio/audiobook_models.dart';
import 'package:floc_music/features/audio/audiobook_source.dart';
import 'package:floc_music/features/audio/qtfm/qtfm_client.dart';
import 'package:floc_music/features/audio/qtfm/qtfm_source.dart';

import '../../music_sdk/_fake_dio.dart';

void main() {
  test('signs audiostream URLs like the web player (HMAC-MD5)', () {
    final url = QtfmClient.signedStreamUrl(
      '455732',
      '23535161',
      now: DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
    expect(
      url,
      'https://audio.qtfm.cn/audiostream/redirect/455732/23535161'
      '?access_token=&device_id=MOBILESITE&qingting_id=&t=1700000000000'
      '&sign=0630d31ab45f829edee573d2a83ed7d4',
    );
  });

  test('search keeps only on-demand channels', () async {
    final source = QtfmSource(
      QtfmClient(
        dio: fakeDio(
          (o) => {
            'errcode': 0,
            'data': {
              'data': {
                'docs': [
                  {
                    'id': 455732,
                    'id_str': '455732',
                    'title': '鬼吹灯全集',
                    'type': 'channel_ondemand',
                    'podcaster': '阅文听书',
                    'cover': 'http://pic.qtfm.cn/a.jpg!200',
                    'program_count': 350,
                  },
                  {'id': 1, 'title': '某电台', 'type': 'channel_live'},
                ],
              },
            },
          },
        ),
      ),
    );
    final books = await source.search('鬼吹灯');
    expect(books, hasLength(1));
    final b = books.single;
    expect(b.id, '455732');
    expect(b.source, 'qtfm');
    expect(b.author, '阅文听书');
    expect(b.cover, 'https://pic.qtfm.cn/a.jpg!200');
    expect(b.totalEpisodes, 350);
  });

  test('episodePage fetches version, indexes globally, marks paid', () async {
    final requests = <String>[];
    final source = QtfmSource(
      QtfmClient(
        dio: fakeDio((o) {
          requests.add(o.uri.toString());
          if (o.path.contains('/v3/channel/')) {
            return {
              'errorno': 0,
              'data': {'v': 'ver1', 'title': 'x', 'program_count': '102'},
            };
          }
          return {
            'errorno': 0,
            'data': {
              'total': 102,
              'programs': [
                {'id': 101, 'title': '第101集', 'isfree': true},
                {'id': 102, 'title': '第102集', 'fee': 0.2},
              ],
            },
          };
        }),
      ),
    );
    final eps = await source.episodePage(
      const AudioBook(id: '455732', name: 'x', source: 'qtfm'),
      2,
    );
    expect(requests.last, contains('/channel/455732/programs/ver1?curpage=2'));
    expect(eps.map((e) => e.index), [100, 101]);
    expect(eps[0].title, '第101集');
    expect(eps[1].title, '${QtfmSource.paidPrefix}第102集');
    expect(eps[1].cid, '102');
  });

  test('resolve returns the redirect target', () async {
    final source = QtfmSource(
      QtfmClient(
        dio: fakeDio(
          (o) => const FakeHttpResponse(
            statusCode: 302,
            body: 'Found',
            headers: {
              'location': ['https://cdn.qtfm.cn/m4a/a_24.m4a?auth_key=k'],
            },
          ),
        ),
      ),
    );
    expect(
      await source.resolveAudioUrl('455732', '1'),
      'https://cdn.qtfm.cn/m4a/a_24.m4a?auth_key=k',
    );
  });

  test('a paid program fails fast as non-retryable', () async {
    final source = QtfmSource(
      QtfmClient(
        dio: fakeDio(
          (o) => const FakeHttpResponse(
            statusCode: 401,
            body: {'errorno': 2007, 'errormsg': '用户未购买'},
          ),
        ),
      ),
    );
    await expectLater(
      source.resolveAudioUrl('455732', '2'),
      throwsA(
        isA<AudiobookException>().having(
          (e) => e.retryable,
          'retryable',
          false,
        ),
      ),
    );
  });
}
