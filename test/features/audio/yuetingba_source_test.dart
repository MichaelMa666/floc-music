import 'package:flutter_test/flutter_test.dart';
import 'package:floc_music/features/audio/audiobook_models.dart';
import 'package:floc_music/features/audio/audiobook_source.dart';
import 'package:floc_music/features/audio/yuetingba/yuetingba_client.dart';
import 'package:floc_music/features/audio/yuetingba/yuetingba_source.dart';

import '../../music_sdk/_fake_dio.dart';

const _bookId = '3a013105-f4db-1a8d-9e63-222bcd1dd55d';
const _tingId = '3a047e51-d36f-907d-d6c1-0a067ce37a59';

const _searchHtml =
    '''
<h1 class="section-box-title">搜索结果</h1>
<div class="col-md-12">
  <div class="col-md-12 col-xs-12 section-box-list-item">
    <div class="box-list-item-img">
    <a target="_blank" href="/book/detail/$_bookId/0"><img src="/myfiles/host/listen/a_thumb.webp" alt="鬼吹灯" class="img-thumbnail"></a>
    </div>
    <div class="box-list-item-text">
    <div class="box-list-item-text-title"><a target="_blank" href="/book/detail/$_bookId/0">鬼吹灯</a></div>
      <div class="box-list-item-text-autspeaker">
        <i class=" lnr lnr-user" title="作者" alt="作者"></i>
        <span title="天下霸唱"><a href="/search?type=2&name=天下霸唱">天下霸唱</a></span>
        <i class=" lnr lnr-mic" title="主播" alt="主播"></i>
        <span title="周建龙">
          <a href="/search?type=3&name=周建龙">周建龙</a>
        </span>
      </div>
      <div class="box-list-item-text-intro text-desc-content">摸金校尉
<br /><br />
探险 &amp; 解谜</div>
    </div>
  </div>
</div>
''';

const _detailHtml = '''
<title>鬼吹灯有声小说在线听-主播:周建龙-悦听吧</title>
<div class="col-md-12 col-sm-12 col-xs-12 hidden-sm hidden-md  hidden-lg"><h1 class="book-detail-title">鬼吹灯</h1></div>
<div class="books-detail-img">
    <img src="http://www.yuetingba.cn/myfiles/host/listen/c_thumb.webp" alt="x" class="img-thumbnail">
</div>
<div class="col-md-6 col-xs-12"><span class="text-desc-title">作  者：</span><span class="text-desc-content"><a href="/search?type=2&name=天下霸唱" target="_blank">天下霸唱</a></span></div>
<div class="col-md-6">
    <span class="text-desc-title">演  播：</span>
    <span class="text-desc-content">
                <a href="/search?type=3&name=周建龙" target="_blank">周建龙</a>
            <span></span>
    </span>
</div>
<div class="col-md-6 col-xs-6"><span class="text-desc-title">集  数：</span><span class="text-desc-content">428</span></div>
<div class="col-md-12 text-desc-title"><h4>内容简介：</h4></div>
<div class="col-md-12 text-desc-content"><p>经典探险小说。</p></div>
''';

void main() {
  test('parseSearch reads id, name, credit, cover and intro', () {
    final books = YuetingbaSource.parseSearch(_searchHtml);
    expect(books, hasLength(1));
    final b = books.single;
    expect(b.id, _bookId);
    expect(b.name, '鬼吹灯');
    expect(b.source, 'yuetingba');
    expect(b.sourceLabel, '悦听');
    expect(b.author, '天下霸唱 · 周建龙');
    expect(b.cover, 'http://www.yuetingba.cn/myfiles/host/listen/a_thumb.webp');
    expect(b.intro, '摸金校尉\n探险 & 解谜');
  });

  test('parseDetail reads total episodes and intro', () {
    final b = YuetingbaSource.parseDetail(_bookId, _detailHtml);
    expect(b.name, '鬼吹灯');
    expect(b.author, '天下霸唱 · 周建龙');
    expect(b.cover, 'http://www.yuetingba.cn/myfiles/host/listen/c_thumb.webp');
    expect(b.totalEpisodes, 428);
    expect(b.intro, '经典探险小说。');
  });

  test('episodePage pages the catalog API with global indexes', () async {
    final uris = <Uri>[];
    final source = YuetingbaSource(
      YuetingbaClient(
        dio: fakeDio((o) {
          uris.add(o.uri);
          return {
            'total': 428,
            'skip': 400,
            'take': 200,
            'items': [
              {'id': 'a', 'tingNo': 401, 'title': '401_第8卷'},
              {'id': 'b', 'tingNo': 402, 'title': '402_第8卷'},
            ],
          };
        }),
      ),
    );
    final eps = await source.episodePage(
      const AudioBook(id: _bookId, name: '鬼吹灯', source: 'yuetingba'),
      3,
    );
    expect(uris.single.path, '/api/app/docs-listen/ting-catalog/$_bookId');
    expect(uris.single.queryParameters, {'skip': '400', 'take': '200'});
    expect(eps.map((e) => (e.cid, e.index, e.title)), [
      ('a', 400, '401_第8卷'),
      ('b', 401, '402_第8卷'),
    ]);
  });

  test(
    'resolveAudioUrl returns the text URL, encoded, with device id',
    () async {
      final headers = <String, dynamic>{};
      final source = YuetingbaSource(
        YuetingbaClient(
          deviceId: '1700000000000',
          dio: fakeDio((o) {
            expect(o.uri.path, '/api/app/docs-listen/$_tingId/audio-url');
            headers.addAll(o.headers);
            return FakeHttpResponse(
              statusCode: 200,
              body: 'http://1.2.3.4:5/listen/鬼吹灯/x.mp3?token=t&expire=1\n',
              headers: {
                'content-type': ['text/plain; charset=utf-8'],
              },
            );
          }),
        ),
      );
      final url = await source.resolveAudioUrl(_bookId, _tingId);
      expect(
        url,
        'http://1.2.3.4:5/listen/%E9%AC%BC%E5%90%B9%E7%81%AF/x.mp3'
        '?token=t&expire=1',
      );
      expect(headers['X-Ytb-Device'], '1700000000000');
    },
  );

  test('parseAudioUrlBody accepts JSON string / object bodies', () {
    expect(
      YuetingbaClient.parseAudioUrlBody('"http://a/b.mp3"'),
      'http://a/b.mp3',
    );
    expect(
      YuetingbaClient.parseAudioUrlBody('{"url":"http://a/b.mp3"}'),
      'http://a/b.mp3',
    );
    expect(YuetingbaClient.parseAudioUrlBody('<html>'), isNull);
  });

  for (final (code, body, message) in [
    (429, {'retryAfter': 25, 'limit': 10, 'window': 60}, '切换太频繁，请 25 秒后再试'),
    (
      404,
      {
        'error': {'message': '实体 Ting 不存在'},
      },
      '该集暂无可用音源',
    ),
  ]) {
    test('resolveAudioUrl maps HTTP $code to a non-retryable error', () {
      final source = YuetingbaSource(
        YuetingbaClient(
          dio: fakeDio((_) => FakeHttpResponse(statusCode: code, body: body)),
        ),
      );
      expect(
        source.resolveAudioUrl(_bookId, _tingId),
        throwsA(
          isA<AudiobookException>()
              .having((e) => e.message, 'message', message)
              .having((e) => e.retryable, 'retryable', false),
        ),
      );
    });
  }
}
