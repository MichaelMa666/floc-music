import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floc_music/features/audio/audiobook_source.dart';
import 'package:floc_music/features/audio/ting39/ting39_client.dart';
import 'package:floc_music/features/audio/ting39/ting39_source.dart';

import '../../music_sdk/_fake_dio.dart';

void main() {
  Ting39Source sourceWithPlayerHtml(
    String playerHtml, {
    List<RequestOptions>? requests,
  }) {
    final dio = fakeDio((options) {
      requests?.add(options);
      if (options.path.contains('/tingshu/2606/2544.html')) {
        return '<iframe src="/player.html?nid=2606&cid=2544&site=16">';
      }
      if (options.path.contains('/player.html')) return playerHtml;
      throw StateError('Unexpected request: ${options.path}');
    });
    return Ting39Source(Ting39Client(dio: dio));
  }

  group('Ting39Source.resolveAudioUrl', () {
    test(
      'parses double-quoted variables and a multiline mp3 expression',
      () async {
        final source = sourceWithPlayerHtml(r'''
        <script>
          const url12 = "https:\/\/cdn.example.com\/book\/25";
          let suffix = ".m4a?sign=a&amp;expires=2";
          window.player = {
            mp3:
              "" + url12 + suffix,
            autoplay: false
          };
        </script>
      ''');

        expect(
          await source.resolveAudioUrl('2606', '2544'),
          'https://cdn.example.com/book/25.m4a?sign=a&expires=2',
        );
      },
    );

    test('continues to parse the original single-quoted format', () async {
      final source = sourceWithPlayerHtml("""
        <script>
          var url123 = 'https://cdn.example.com/audio';
          var player = {mp3: '' + url123 + '.mp3', autoplay: true};
        </script>
      """);

      expect(
        await source.resolveAudioUrl('2606', '2544'),
        'https://cdn.example.com/audio.mp3',
      );
    });

    test('resolves vars that are themselves concatenations', () async {
      // Live format seen 2026-12: the sign lives in a var built from another.
      final source = sourceWithPlayerHtml("""
        <script>
          var url98;
          var murl98;
          murl98 = '.mp3';
          url98 = ''+murl98+'?tid=6p4a2a&sign=17_abc%3D';
          \$(document).ready(function(){
            \$("#p").jPlayer({ready: function (event) {
              \$(this).jPlayer("setMedia", {
          mp3:'https://audio.example.com/audios/b8/25/19'+url98+''
              }).jPlayer("play");
            }});
          });
        </script>
      """);

      expect(
        await source.resolveAudioUrl('2606', '2544'),
        'https://audio.example.com/audios/b8/25/19.mp3?tid=6p4a2a&sign=17_abc%3D',
      );
    });

    test('reports an episode without a source as non-retryable', () async {
      final requests = <RequestOptions>[];
      final source = sourceWithPlayerHtml('此音频不再提供在线播放', requests: requests);

      await expectLater(
        source.resolveAudioUrl('2606', '2544'),
        throwsA(
          isA<AudiobookException>()
              .having((e) => e.message, 'message', '该集暂无可用音源')
              .having((e) => e.retryable, 'retryable', isFalse),
        ),
      );
      expect(requests, hasLength(2));
    });
  });
  group('Ting39Source.search', () {
    test(
      'does not reuse the PHP session (ting39 throttles per session)',
      () async {
        final cookies = <String?>[];
        final dio = fakeDio((o) {
          cookies.add(o.headers['Cookie'] as String?);
          return FakeHttpResponse(
            statusCode: 200,
            body: '<ul class="list-works"></ul>',
            headers: {
              'content-type': ['text/html'],
              'set-cookie': ['PHPSESSID=abc; path=/'],
            },
          );
        });
        final source = Ting39Source(Ting39Client(dio: dio));
        await source.search('一');
        await source.search('二');
        expect(
          cookies.whereType<String>().where((c) => c.contains('PHPSESSID')),
          isEmpty,
        );
      },
    );

    test(
      'surfaces the throttle page instead of returning no results',
      () async {
        final source = Ting39Source(
          Ting39Client(dio: fakeDio((o) => '抱歉，您在 30 秒内只能进行一次搜索。')),
        );
        await expectLater(
          source.search('仙逆'),
          throwsA(isA<AudiobookException>()),
        );
      },
    );
  });
}
