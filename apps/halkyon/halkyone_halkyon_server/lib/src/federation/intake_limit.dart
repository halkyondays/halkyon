import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_halkyon_server/src/instance/public_suffix.dart';
import 'package:serverpod/serverpod.dart';

/// How much is taken from other servers in an hour, counted in this process:
/// by the domain registered for a server, as whoever has one may name any
/// number of servers below it, and whatever becomes of what was taken, as
/// they may delete it and send more.
final class IntakeLimit._() {
  /// [pod]'s.
  factory of(Serverpod pod) => _onPod[pod] ??= IntakeLimit._();

  static final _onPod = Expando<IntakeLimit>('Intake limit');

  final _limiters = <String, RateLimiter>{};

  /// Whether [key] has had its [anHour] of [what] within about an hour;
  /// counts one more where it hasn't.
  bool isTooMuch(String what, String key, {required int anHour}) =>
      _limiters
          .putIfAbsent(
            what,
            () => RateLimiter(
              SenderLimit(burst: anHour, perMinute: (anHour / 60).ceil()),
            ),
          )
          .take(key) !=
      null;
}

/// The domain registered for [host], or [host] itself where it is under none,
/// as an address.
String domainOf(String host) =>
    _suffixes.registrableDomain(host) ?? host.toLowerCase();

final _suffixes = PublicSuffixList.read();
