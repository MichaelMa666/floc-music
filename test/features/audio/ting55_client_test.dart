import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floc_music/features/audio/ting55/ting55_client.dart';

import '../../music_sdk/_fake_dio.dart';

void main() {
  test('converts a 503 response to a concise retryable message', () async {
    final dio = fakeDio(
      (_) => const FakeHttpResponse(statusCode: 503, body: 'unavailable'),
    );
    final client = Ting55Client(dio: dio);

    await expectLater(
      client.getHtml('https://ting55.com/book/1-1'),
      throwsA(
        isA<Ting55Exception>()
            .having((e) => e.message, 'message', '音源服务暂时不可用（503），请稍后重试')
            .having((e) => e.statusCode, 'statusCode', 503)
            .having((e) => e.retryable, 'retryable', isTrue),
      ),
    );

    final adapter = dio.httpClientAdapter as FakeHttpAdapter;
    expect(adapter.requests, hasLength(3));
  });

  group('ensureAudioAvailable', () {
    const url = 'https://image.kaolafm.net/mz/audios/201501/x.mp3';

    test('a deleted file (404) is a clear, non-retryable error', () async {
      final client = Ting55Client(
        dio: fakeDio(
          (_) => const FakeHttpResponse(statusCode: 404, body: 'NoSuchKey'),
        ),
      );
      await expectLater(
        client.ensureAudioAvailable(url),
        throwsA(
          isA<Ting55Exception>()
              .having((e) => e.message, 'message', '该集音频在恋听网已失效，请换个源搜索')
              .having((e) => e.retryable, 'retryable', isFalse),
        ),
      );
    });

    test('a playable file passes and asks for one byte only', () async {
      final dio = fakeDio(
        (_) => const FakeHttpResponse(statusCode: 206, body: 'x'),
      );
      await Ting55Client(dio: dio).ensureAudioAvailable(url);
      final adapter = dio.httpClientAdapter as FakeHttpAdapter;
      expect(adapter.requests.single.headers['Range'], 'bytes=0-0');
    });

    test('network trouble while probing does not block playback', () async {
      final client = Ting55Client(
        dio: fakeDio(
          (o) => DioException.connectionError(
            requestOptions: o,
            reason: 'offline',
          ),
        ),
      );
      await client.ensureAudioAvailable(url);
    });
  });
}
