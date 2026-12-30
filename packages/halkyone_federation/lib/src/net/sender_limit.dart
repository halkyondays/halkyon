import 'package:clock/clock.dart';
import 'package:meta/meta.dart';

/// How much one server may send before it is told to come back later
/// (`429` with `Retry-After`, after which others try again by themselves):
/// [burst] at once, and [perMinute] over time.
@immutable
final class const SenderLimit({
  final int burst = 1000,
  final int perMinute = 300,
}) {
  this : assert(burst > 0), assert(perMinute > 0);
}

class _Bucket(var double level, var DateTime at) {
  DateTime? reportedAt;
}

/// Counts by key against a [SenderLimit], in this process's memory: each
/// key has a bucket of [SenderLimit.burst], filled again at
/// [SenderLimit.perMinute].
final class RateLimiter(final SenderLimit _limit) {
  /// The least recently used first, which go where there are too many.
  final _buckets = <String, _Bucket>{};

  static const _maxBuckets = 10000;

  _Bucket _bucket(String key) {
    final now = clock.now();
    final bucket =
        _buckets.remove(key) ?? _Bucket(_limit.burst.toDouble(), now);
    final minutes = now.difference(bucket.at).inMicroseconds / 60e6;
    if (minutes > 0) {
      bucket.level = (bucket.level + minutes * _limit.perMinute).clamp(
        0,
        _limit.burst.toDouble(),
      );
    }
    bucket.at = now;
    if (_buckets.length >= _maxBuckets) {
      _buckets.remove(_buckets.keys.first);
    }
    return _buckets[key] = bucket;
  }

  /// How long until [key] has room for one more; null where it has now. Keeps
  /// nothing for a key not counted yet, as anyone may claim one.
  Duration? waitFor(String key) {
    if (!_buckets.containsKey(key)) {
      return null;
    }
    final missing = 1 - _bucket(key).level;
    return missing <= 0
        ? null
        : Duration(
            microseconds: (missing / _limit.perMinute * 60e6).ceil(),
          );
  }

  /// Counts one more for [key], or, where it has no room, counts nothing and
  /// returns how long until it has.
  Duration? take(String key) {
    final wait = waitFor(key);
    if (wait == null) {
      _bucket(key).level -= 1;
    }
    return wait;
  }

  /// Takes back what [take] counted for [key].
  void giveBack(String key) {
    if (_buckets.containsKey(key)) {
      final bucket = _bucket(key);
      bucket.level = (bucket.level + 1).clamp(0, _limit.burst.toDouble());
    }
  }

  /// Whether to tell the host that [key] has no room: once an hour.
  bool isWorthReporting(String key) {
    final bucket = _bucket(key);
    final last = bucket.reportedAt;
    if (last != null && bucket.at.difference(last) < const Duration(hours: 1)) {
      return false;
    }
    bucket.reportedAt = bucket.at;
    return true;
  }
}
