import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/helpers/session_cache.dart';
import 'package:seizure_app/core/dtos/result_dto.dart';

void main() {
  test(
    'shares concurrent reads, expires, and supports force refresh',
    () async {
      var now = DateTime(2026);
      final cache = SessionCache<String>(
        ttl: const Duration(seconds: 30),
        now: () => now,
      );
      var calls = 0;
      final pending = Completer<ResultDto<String>>();
      Future<ResultDto<String>> load() {
        calls++;
        return pending.future;
      }

      final a = cache.read('user', load);
      final b = cache.read('user', load);
      expect(calls, 1);
      pending.complete(ResultDto.success('value'));
      expect((await a).data, 'value');
      expect((await b).data, 'value');
      await cache.read('user', load);
      expect(calls, 1);
      await cache.read('user', load, forceRefresh: true);
      expect(calls, 2);
      now = now.add(const Duration(seconds: 31));
      await cache.read('user', load);
      expect(calls, 3);
    },
  );
  test(
    'invalidation rejects late responses and account keys stay separate',
    () async {
      final cache = SessionCache<String>(ttl: const Duration(minutes: 1));
      final pending = Completer<ResultDto<String>>();
      final old = cache.read('old-user', () => pending.future);
      cache.clear();
      final fresh = await cache.read(
        'new-user',
        () async => ResultDto.success('new'),
      );
      pending.complete(ResultDto.success('old'));
      expect((await old).isSuccess, isFalse);
      expect(fresh.data, 'new');
      expect(cache.updatedAt('old-user'), isNull);
    },
  );
  test('failures can be retried immediately', () async {
    final cache = SessionCache<String>(ttl: const Duration(minutes: 1));
    await cache.read('user', () async => ResultDto.failure('Offline'));
    expect(
      (await cache.read('user', () async => ResultDto.success('online'))).data,
      'online',
    );
  });
}
