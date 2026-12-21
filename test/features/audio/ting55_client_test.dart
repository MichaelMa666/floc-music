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
}
