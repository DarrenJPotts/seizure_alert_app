import 'package:seizure_app/core/dtos/result_dto.dart';

/// Shared read cache. Failures are never cached; invalidation also rejects
/// responses started before a write, sign-out or account change.
class SessionCache<T> {
  SessionCache({required this.ttl, DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final Duration ttl;
  final DateTime Function() _now;
  final _values = <String, ({T value, DateTime at})>{};
  final _pending = <String, Future<ResultDto<T>>>{};
  int _generation = 0;

  DateTime? updatedAt(String key) => _values[key]?.at;

  Future<ResultDto<T>> read(
    String key,
    Future<ResultDto<T>> Function() load, {
    bool forceRefresh = false,
  }) {
    final cached = _values[key];
    if (!forceRefresh && cached != null && _now().difference(cached.at) < ttl) {
      return Future.value(ResultDto.success(cached.value));
    }
    final pending = _pending[key];
    if (pending != null) return pending;
    final generation = _generation;
    late Future<ResultDto<T>> request;
    request = Future<ResultDto<T>>.sync(load)
        .then((result) {
          if (generation != _generation) {
            return ResultDto<T>.failure('Data changed. Please refresh.');
          }
          if (result.isSuccess && result.data != null) {
            _values[key] = (value: result.data as T, at: _now());
          }
          return result;
        })
        .whenComplete(() {
          if (identical(_pending[key], request)) _pending.remove(key);
        });
    _pending[key] = request;
    return request;
  }

  void clear() {
    _generation++;
    _values.clear();
    _pending.clear();
  }
}
