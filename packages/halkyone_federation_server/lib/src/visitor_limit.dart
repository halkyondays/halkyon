import 'package:halkyone_federation/halkyone_federation.dart';
import 'package:serverpod/serverpod.dart';

/// Holds each visitor to so much of what anybody may ask, counted in
/// this process: a [SenderLimit] counts servers that prove who they are, and
/// most requests prove nothing.
final class VisitorLimit(
  SenderLimit limit, {

  /// Who asks, such as the address a request came from. Behind a proxy that is
  /// the proxy's for everyone, so a host must tell its visitors apart itself,
  /// from a header only its own proxy can have set.
  required final String Function(Session session) visitorOf,
}) {
  final RateLimiter _limiter = RateLimiter(limit);

  /// What [answer] gives, or `429` where who asks has had their share. One
  /// that [isFree] doesn't count, once it is known to be.
  Future<Response> hold(
    Session session,
    Future<Response> Function() answer, {
    bool Function(Response answer)? isFree,
  }) async {
    final visitor = visitorOf(session);
    // Counted before it is answered, or many at once would all pass.
    final wait = _limiter.take(visitor);
    if (wait != null) {
      if (_limiter.isWorthReporting(visitor)) {
        // Not who: an address is a person's.
        session.log('Too much from one visitor: told to wait.');
      }
      return Response(
        429,
        headers: Headers.fromMap({
          'retry-after': ['${wait.inSeconds + 1}'],
          'cache-control': ['no-store'],
        }),
      );
    }
    final given = await answer();
    if (isFree != null && isFree(given)) {
      _limiter.giveBack(visitor);
    }
    return given;
  }
}
