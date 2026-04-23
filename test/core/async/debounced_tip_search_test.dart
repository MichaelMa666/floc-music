import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floc_music/core/async/debounced_tip_search.dart';

void main() {
  const short = Duration(milliseconds: 30);

  test('fires onSearch once after the debounce window settles', () async {
    final calls = <String>[];
    final d = DebouncedTipSearch(
      debounce: short,
      onSearch: (k, {cancel}) async {
        calls.add(k);
        return ['$k-tip'];
      },
    );

    final f1 = d.query('a');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final f2 = d.query('ab');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final f3 = d.query('abc');

    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(calls, ['abc']);
    expect(await f1, isNull);
    expect(await f2, isNull);
    expect(await f3, ['abc-tip']);
  });

  test('latest-wins: a query fired after onSearch starts invalidates it', () async {
    final d = DebouncedTipSearch(
      debounce: short,
      onSearch: (k, {cancel}) async {
        // Simulate a slow fetch so the next query has time to supersede.
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return ['$k-tip'];
      },
    );

    final f1 = d.query('a');
    await Future<void>.delayed(const Duration(milliseconds: 40)); // onSearch('a') is in flight
    final f2 = d.query('b');

    final r1 = await f1;
    final r2 = await f2;
    expect(r1, isNull, reason: 'first fetch should be dropped');
    expect(r2, ['b-tip']);
  });

  test('cancels the in-flight CancelToken when superseded', () async {
    final tokens = <CancelToken>[];
    final d = DebouncedTipSearch(
      debounce: short,
      onSearch: (k, {cancel}) async {
        if (cancel != null) tokens.add(cancel);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        if (cancel?.isCancelled ?? false) {
          throw DioException.requestCancelled(
            requestOptions: RequestOptions(),
            reason: 'test',
          );
        }
        return [k];
      },
    );

    final f1 = d.query('a');
    await Future<void>.delayed(const Duration(milliseconds: 40));
    final f2 = d.query('b');

    await f1;
    await f2;

    expect(tokens, hasLength(2));
    expect(tokens[0].isCancelled, isTrue);
    expect(tokens[1].isCancelled, isFalse);
  });

  test('propagates errors only for the current generation', () async {
    final d = DebouncedTipSearch(
      debounce: short,
      onSearch: (k, {cancel}) async {
        throw StateError('fail:$k');
      },
    );

    expect(() => d.query('a'), returnsNormally);
    await expectLater(d.query('a'), throwsA(isA<StateError>()));
  });

  test('swallows errors from superseded generations', () async {
    final d = DebouncedTipSearch(
      debounce: short,
      onSearch: (k, {cancel}) async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        throw StateError('fail:$k');
      },
    );

    final f1 = d.query('a');
    await Future<void>.delayed(const Duration(milliseconds: 40));
    final f2 = d.query('b'); // supersedes

    expect(await f1, isNull); // no throw
    await expectLater(f2, throwsA(isA<StateError>()));
  });

  test('dispose cancels the pending timer and aborts in-flight fetch', () async {
    var fired = false;
    final d = DebouncedTipSearch(
      debounce: short,
      onSearch: (k, {cancel}) async {
        fired = true;
        return [k];
      },
    );
    final f = d.query('a');
    d.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(fired, isFalse);
    expect(await f, isNull);
  });

  test('query after dispose no-ops', () async {
    final d = DebouncedTipSearch(
      debounce: short,
      onSearch: (k, {cancel}) async => ['boom'],
    );
    d.dispose();
    expect(await d.query('a'), isNull);
  });
}
