import 'package:clock/clock.dart';
import 'package:halkyone_federation/src/net/sender_limit.dart';
import 'package:test/test.dart';

import '../support/servers.dart';

void main() {
  test('fills again over time, to no more than the burst', () {
    var now = start;
    withClock(Clock(() => now), () {
      final limiter = RateLimiter(const SenderLimit(burst: 2, perMinute: 60));
      expect(
        [for (var i = 0; i < 3; i++) limiter.take('a')],
        [
          null,
          null,
          const Duration(seconds: 1),
        ],
      );
      now = now.add(const Duration(seconds: 1));
      expect([limiter.take('a'), limiter.take('a')], [null, isNotNull]);
      now = now.add(const Duration(days: 1));
      expect(
        [for (var i = 0; i < 3; i++) limiter.take('a')],
        [
          null,
          null,
          isNotNull,
        ],
      );
      // A clock set back neither fills it nor empties it.
      now = now.subtract(const Duration(days: 2));
      expect(limiter.take('a'), const Duration(seconds: 1));
    });
  });

  test('what is given back can be taken again, but no more than the burst', () {
    withClock(Clock.fixed(start), () {
      final limiter = RateLimiter(const SenderLimit(burst: 1, perMinute: 1))
        ..take('a')
        ..giveBack('a')
        ..giveBack('a')
        ..giveBack('b');
      expect([limiter.take('a'), limiter.take('a')], [null, isNotNull]);
      expect([limiter.take('b'), limiter.take('b')], [null, isNotNull]);
    });
  });

  test('many others, asked about or counted, do not free a busy one', () {
    withClock(Clock.fixed(start), () {
      final limiter = RateLimiter(const SenderLimit(burst: 1, perMinute: 1))
        ..take('a');
      for (var i = 0; i < 20000; i++) {
        limiter.waitFor('claimed-$i');
      }
      expect(limiter.waitFor('a'), isNotNull);
      for (var i = 0; i < 20000; i++) {
        limiter.take('real-$i');
        if (i % 5000 == 0) {
          expect(limiter.take('a'), isNotNull);
        }
      }
    });
  });
}
